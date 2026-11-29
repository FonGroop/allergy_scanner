import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/models/scan_failure.dart';
import 'package:allergy_scanner/domain/repositories/repositories.dart';
import 'package:allergy_scanner/ui/app_view_model.dart';
import 'package:allergy_scanner/ui/features/scan/scan_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

const profile = SafetyProfile(
  alias: 'Me',
  subjectType: ProfileSubjectType.self,
  restrictions: [],
);
ScanResult result([String id = 'scan']) => ScanResult(
  id: id,
  source: ScanSource.manual,
  status: ResultStatus.inconclusive,
  product: const ProductInfo(),
  evidence: [],
  matches: [],
  quality: const DataQuality(isComplete: false),
  createdAt: DateTime.now(),
  expiresAt: DateTime.now().add(const Duration(days: 365)),
);

Future<ScanResult?> analyze(ScanViewModel vm) => vm.analyzeIngredients(
  text: 'milk',
  source: ScanSource.manual,
  confirmedComplete: false,
  locale: 'en',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'timeout allows retry and late completion cannot replace new result',
    () async {
      final pending = Completer<ScanResult>();
      final repository = PendingRepository()..scan = pending.future;
      final vm = ScanViewModel(
        repository: repository,
        profile: profile,
        analysisTimeout: const Duration(milliseconds: 10),
      );
      addTearDown(vm.dispose);
      expect(await analyze(vm), isNull);
      expect(vm.error, ScanFailureKind.scanTimeout);
      repository.scan = Future.value(result('new'));
      expect((await analyze(vm))!.id, 'new');
      pending.complete(result('old'));
      await Future<void>.delayed(Duration.zero);
      expect(vm.result!.id, 'new');
    },
  );

  test(
    'disposing an in-flight view model does not notify or return a result',
    () async {
      final pending = Completer<ScanResult>();
      final vm = ScanViewModel(
        repository: PendingRepository()..scan = pending.future,
        profile: profile,
      );
      final future = analyze(vm);
      vm.dispose();
      pending.complete(result());
      expect(await future, isNull);
    },
  );

  for (final tokenStage in ['id', 'appCheck']) {
    test(
      '$tokenStage authentication stall is covered by overall deadline',
      () async {
        var requests = 0;
        final repository = RemoteScanRepository(
          baseUrl: 'http://api.test',
          authRepository: StalledAuth(tokenStage),
          historyStore: MemoryStore(),
          client: MockClient((_) async {
            requests++;
            return http.Response('{}', 200);
          }),
        );
        final vm = ScanViewModel(
          repository: repository,
          profile: profile,
          analysisTimeout: const Duration(milliseconds: 10),
        );
        addTearDown(vm.dispose);
        expect(await analyze(vm), isNull);
        expect(vm.error, ScanFailureKind.scanTimeout);
        expect(requests, 0);
      },
    );
  }

  test(
    'a late token does not send a request after the repository deadline',
    () async {
      final token = Completer<String?>();
      var requests = 0;
      final repository = RemoteScanRepository(
        baseUrl: 'http://api.test',
        authRepository: DeferredAuth(token),
        historyStore: MemoryStore(),
        analysisTimeout: const Duration(milliseconds: 10),
        client: MockClient((_) async {
          requests++;
          return http.Response('{}', 200);
        }),
      );
      await expectLater(
        repository.analyzeBarcode(
          barcode: '5901234123457',
          profile: profile,
          locale: 'en',
        ),
        throwsA(isA<TimeoutException>()),
      );
      token.complete(null);
      await Future<void>.delayed(Duration.zero);
      expect(requests, 0);
    },
  );

  final cases = <String, (Future<http.Response> Function(), ScanFailureKind)>{
    'connection refused': (
      () async => throw const SocketException('private address'),
      ScanFailureKind.networkUnavailable,
    ),
    'HTTP timeout': (
      () => Completer<http.Response>().future,
      ScanFailureKind.scanTimeout,
    ),
    'malformed JSON': (
      () async => http.Response('not json', 200),
      ScanFailureKind.unexpectedFailure,
    ),
    'malformed result': (
      () async => http.Response('{}', 200),
      ScanFailureKind.unexpectedFailure,
    ),
    'authentication': (
      () async => http.Response('private server detail', 401),
      ScanFailureKind.authenticationFailed,
    ),
  };
  for (final entry in cases.entries) {
    test('${entry.key} produces a typed failure', () async {
      final repository = RemoteScanRepository(
        baseUrl: 'http://api.test',
        authRepository: FakeAuthRepository(),
        historyStore: MemoryStore(),
        httpTimeout: const Duration(milliseconds: 10),
        client: MockClient((_) => entry.value.$1()),
      );
      final vm = ScanViewModel(repository: repository, profile: profile);
      addTearDown(vm.dispose);
      expect(await analyze(vm), isNull);
      expect(vm.error, entry.value.$2);
    });
  }

  test(
    'stalled history write does not block result; refresh can retry it',
    () async {
      final store = MemoryStore()..stall = true;
      final repository = RemoteScanRepository(
        baseUrl: 'http://api.test',
        authRepository: FakeAuthRepository(),
        historyStore: store,
        historyTimeout: const Duration(milliseconds: 10),
        client: MockClient(
          (_) async => http.Response(jsonEncode(result().toJson()), 200),
        ),
      );
      final vm = ScanViewModel(repository: repository, profile: profile);
      addTearDown(vm.dispose);
      expect(await analyze(vm), isNotNull);
      await expectLater(repository.loadHistory(), throwsA(isA<ScanFailure>()));
      store.stall = false;
      expect(await repository.loadHistory(), hasLength(1));
    },
  );

  test(
    'history timeout preserves existing and new results and retries cleanly',
    () async {
      final repository = PendingRepository()
        ..history = Future.value([result('existing')]);
      final app = AppViewModel(
        AppDependencies(
          environment: const AppEnvironment(
            name: 'test',
            apiBaseUrl: '',
            firebaseEnabled: false,
          ),
          authRepository: FakeAuthRepository(),
          profileRepository: MemoryProfileRepository(),
          scanRepository: repository,
          ocrService: FakeOcrService(),
        ),
        historyTimeout: const Duration(milliseconds: 10),
      );
      addTearDown(app.dispose);
      await app.initialize();
      final pending = Completer<List<ScanResult>>();
      repository.history = pending.future;
      app.acceptScanResult(result('new'));
      await app.refreshHistory();
      expect(app.history.map((s) => s.id), containsAll(['existing', 'new']));
      expect(app.historyWarning, isTrue);
      repository.history = Future.value([result('new'), result('existing')]);
      await app.refreshHistory();
      expect(app.historyWarning, isFalse);
      pending.complete([]);
      await Future<void>.delayed(Duration.zero);
      expect(app.history, hasLength(2));
    },
  );
}

class PendingRepository implements ScanRepository {
  Future<ScanResult> scan = Future.value(result());
  Future<List<ScanResult>> history = Future.value([]);
  @override
  Future<ScanResult> analyzeBarcode({
    required String barcode,
    required SafetyProfile profile,
    required String locale,
    List<CheckedPerson> household = const [],
  }) => scan;
  @override
  Future<ScanResult> analyzeIngredients({
    required String text,
    required ScanSource source,
    required SafetyProfile profile,
    required bool userConfirmedCompleteLabel,
    required String locale,
    List<CheckedPerson> household = const [],
  }) => scan;
  @override
  Future<List<ScanResult>> loadHistory() => history;
  @override
  Future<void> deleteScan(String scanId) async {}
  @override
  Future<void> deleteAllScans() async {}
}

class StalledAuth extends FakeAuthRepository {
  StalledAuth(this.stage);
  final String stage;
  @override
  Future<String?> idToken() =>
      stage == 'id' ? Completer<String?>().future : super.idToken();
  @override
  Future<String?> appCheckToken() =>
      stage == 'appCheck' ? Completer<String?>().future : super.appCheckToken();
}

class MemoryStore implements ScanResultStore {
  bool stall = false;
  final Map<String, ScanResult> results = {};
  @override
  Future<void> saveResult(ScanResult result) async {
    if (stall) return Completer<void>().future;
    results[result.id] = result;
  }

  @override
  Future<List<ScanResult>> loadHistory() async => results.values.toList();
  @override
  Future<void> deleteScan(String scanId) async => results.remove(scanId);
  @override
  Future<void> deleteAllScans() async => results.clear();
}

class DeferredAuth extends FakeAuthRepository {
  DeferredAuth(this.token);
  final Completer<String?> token;
  @override
  Future<String?> idToken() => token.future;
}
