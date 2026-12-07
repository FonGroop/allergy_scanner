import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/device_scan_store.dart';
import 'package:allergy_scanner/data/repositories/history_sync.dart';
import 'package:allergy_scanner/data/repositories/profile_repositories.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/account_service.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/data/services/backend_client.dart';
import 'package:allergy_scanner/data/services/label_correction_service.dart';
import 'package:allergy_scanner/domain/catalog/ingredient_vocabulary.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/models/scan_failure.dart';
import 'package:allergy_scanner/domain/repositories/repositories.dart';
import 'package:allergy_scanner/ui/app_view_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final consent = ConsentRecord(
    version: SavedScanSetup.consentVersion,
    acceptedAt: DateTime.utc(2026, 1),
    adultConfirmed: true,
    healthDataConsent: true,
  );
  final profile = SafetyProfile(
    subjectType: ProfileSubjectType.self,
    alias: 'Saved allergy profile',
    restrictions: [
      for (final id in ['en:gluten', 'en:soybeans', 'en:milk'])
        IngredientVocabulary.byId(id)!.restriction,
    ],
  );
  const server = 'https://backend.test';
  late Directory directory;
  late _Identity identity;
  late DeviceScanStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('offline-scan-test');
    identity = _Identity();
    store = DeviceScanStore(
      identity: identity,
      server: server,
      directory: () async => directory,
    );
  });

  tearDown(() async {
    await identity.changes.close();
    await deleteWhenIdle(directory);
  });

  AppDependencies dependencies(http.Client transport) {
    final client = BackendClient(
      baseUrl: server,
      authRepository: identity,
      client: transport,
    );
    return AppDependencies(
      environment: const AppEnvironment(
        name: 'test',
        apiBaseUrl: server,
        firebaseEnabled: true,
      ),
      authRepository: identity,
      accountService: AccountService(
        baseUrl: server,
        authRepository: identity,
        client: transport,
      ),
      profileRepository: RemoteProfileRepository(client: client),
      scanRepository: RemoteScanRepository(
        baseUrl: server,
        authRepository: identity,
        historyStore: RemoteScanResultStore(client: client),
        client: transport,
      ),
      ocrService: FakeOcrService(),
      deviceData: store,
      historySync: HistorySync(device: store, client: client),
      localLabelRepository: LocalScanRepository(historyStore: store),
      labelCorrections: LabelCorrectionService(client),
    );
  }

  http.Response jsonResponse(Object? value) => http.Response(
    jsonEncode(value),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  test(
    'setup is encrypted and a cold offline launch can scan and reopen history',
    () async {
      final requests = <http.Request>[];
      Completer<http.Response>? unavailable;
      final backgroundRequests = Completer<void>();
      var blockedRequests = 0;
      final transport = MockClient((request) async {
        requests.add(request);
        if (unavailable case final pending?) {
          if (++blockedRequests == 3) backgroundRequests.complete();
          return pending.future;
        }
        return switch (request.url.path) {
          '/v1/profile' => jsonResponse(profile.toJson()),
          '/v1/consents/2026-08' => jsonResponse(consent.toJson()),
          '/v1/scans' => jsonResponse([]),
          '/v1/label-corrections' => jsonResponse({'available': false}),
          _ => throw StateError('Unexpected request'),
        };
      });
      final deps = dependencies(transport);
      final online = AppViewModel(deps);
      await online.initialize();
      expect(online.profile, profile);
      expect(online.profileSavedAt, isNotNull);
      await online.refreshOnline();
      online.dispose();

      unavailable = Completer<http.Response>();
      final offline = AppViewModel(deps);
      addTearDown(offline.dispose);
      await offline.initialize().timeout(const Duration(seconds: 1));
      expect(offline.loadState, AppLoadState.ready);
      expect(offline.profile, profile);
      await backgroundRequests.future.timeout(const Duration(seconds: 1));
      final requestCount = requests.length;
      const text = 'Składniki: mąka pszenna. Może zawierać soję.';
      final result = await deps.localLabelRepository!.analyzeIngredients(
        text: text,
        source: ScanSource.labelOcr,
        profile: offline.profile!,
        userConfirmedCompleteLabel: true,
        locale: 'pl',
      );
      offline.acceptScanResult(
        result,
        labelText: text,
        analyzedProfile: profile,
        analyzedUid: identity.currentUid,
      );
      expect(result.status, ResultStatus.danger);
      expect(
        {for (final match in result.matches) match.evidence.location},
        {EvidenceLocation.mainIngredient, EvidenceLocation.traceStatement},
      );
      expect(requests, hasLength(requestCount));
      expect(offline.deviceHistory.single.id, result.id);
      expect(offline.onlineHistory, isEmpty);

      final reopened = AppViewModel(deps);
      addTearDown(reopened.dispose);
      await reopened.initialize().timeout(const Duration(seconds: 1));
      expect(reopened.deviceHistory.single.id, result.id);

      for (final file
          in directory.listSync(recursive: true).whereType<File>()) {
        final bytes = await file.readAsBytes();
        expect(
          utf8.decode(bytes, allowMalformed: true),
          isNot(contains('pszenna')),
        );
        expect(
          utf8.decode(bytes, allowMalformed: true),
          isNot(contains(profile.alias)),
        );
      }

      unavailable.complete(http.Response('', 503));
      await expectLater(
        reopened.exportData(),
        throwsA(isA<AccountApiException>()),
      );
      expect(
        requests.map((request) => request.url.path),
        contains('/v1/account/export'),
      );
      await reopened.refreshOnline();
      expect(reopened.profile, profile);
      expect(reopened.deviceHistory.single.id, result.id);
      // The only write is the structured result going to the account's
      // history; it stays queued while the server cannot take it.
      expect(
        {
          for (final request in requests)
            if (request.method != 'GET') request.url.path,
        },
        {'/v1/scans/device'},
      );
      expect(reopened.isPendingUpload(result.id), isTrue);
      await reopened.deleteScan(result.id);
      expect(await store.loadHistory(), isEmpty);
      expect(reopened.history, isEmpty);
    },
  );

  test(
    'sign-out drops the profile and pending export across restart',
    () async {
      final pending = Completer<http.Response>();
      final requested = Completer<void>();
      final deps = dependencies(
        MockClient((request) async {
          if (request.url.path == '/v1/account/export') {
            requested.complete();
            return pending.future;
          }
          final owner = identity.currentUid;
          return switch (request.url.path) {
            '/v1/profile' => jsonResponse(
              owner == 'test-user' ? profile.toJson() : null,
            ),
            '/v1/consents/2026-08' => jsonResponse(
              owner == 'test-user' ? consent.toJson() : null,
            ),
            '/v1/scans' => jsonResponse([]),
            '/v1/label-corrections' => jsonResponse({'available': false}),
            _ => throw StateError('Unexpected request'),
          };
        }),
      );
      final app = AppViewModel(deps);
      addTearDown(app.dispose);
      await app.initialize();
      expect(app.profile, profile);
      final export = expectLater(app.exportData(), throwsA(isA<ScanFailure>()));
      await requested.future;
      await app.signOut();
      expect(app.loadState, AppLoadState.signedOut);
      expect(app.profile, isNull);
      expect(app.history, isEmpty);
      pending.complete(jsonResponse({'alias': profile.alias}));
      await export;

      final restarted = AppViewModel(deps);
      addTearDown(restarted.dispose);
      await restarted.initialize();
      expect(restarted.loadState, AppLoadState.signedOut);
      identity.changeUid('another-user');
      await restarted.initialize();
      expect(restarted.hasConsent, isFalse);
      expect(restarted.profile, isNull);
      expect(restarted.history, isEmpty);
    },
  );

  test(
    'a fresh offline install cannot use another account’s profile',
    () async {
      await store.saveSetup(
        'test-user',
        SavedScanSetup(profile, consent, DateTime.now()),
      );
      identity.changeUid('other-user');
      expect(await store.loadSetup('other-user'), isNull);
      await expectLater(
        store.loadSetup('test-user'),
        throwsA(isA<ScanFailure>()),
      );
      final deps = dependencies(
        MockClient((_) async => http.Response('', 503)),
      );
      final app = AppViewModel(deps);
      addTearDown(app.dispose);
      await app.initialize();
      expect(app.loadState, AppLoadState.failure);
      expect(app.error, ScanFailureKind.networkUnavailable);
      expect(app.profile, isNull);
      expect(app.history, isEmpty);
    },
  );

  test(
    'provider failure keeps the local result and a retry only adds possible matches',
    () async {
      var checkCalls = 0;
      const text = 'Składniki: mąka pszenna. Może zawierać m1eko.';
      final deps = dependencies(
        MockClient((request) async {
          if (request.url.path == '/v1/scans/device') {
            return http.Response('', 204);
          }
          if (request.method == 'POST') {
            expect(request.url.path, '/v1/label-corrections');
            expect(jsonDecode(request.body), {'text': text});
            if (++checkCalls == 1) return http.Response('', 503);
            return jsonResponse([
              {
                'original': {
                  'text': 'm1eko',
                  'location': 'traceStatement',
                  'sourceSpan': 'm1eko',
                },
                'suggested': {
                  'text': 'mleko',
                  'location': 'traceStatement',
                  'sourceSpan': 'm1eko',
                },
              },
              {
                'original': {'text': 'absent', 'location': 'traceStatement'},
                'suggested': {'text': 'soy', 'location': 'traceStatement'},
              },
            ]);
          }
          return switch (request.url.path) {
            '/v1/profile' => jsonResponse(profile.toJson()),
            '/v1/consents/2026-08' => jsonResponse(consent.toJson()),
            '/v1/scans' => jsonResponse([]),
            '/v1/label-corrections' => jsonResponse({'available': true}),
            _ => throw StateError('Unexpected request'),
          };
        }),
      );
      final app = AppViewModel(deps);
      addTearDown(app.dispose);
      await app.initialize();
      await app.refreshOnline();
      final result = await deps.localLabelRepository!.analyzeIngredients(
        text: text,
        source: ScanSource.labelOcr,
        profile: profile,
        userConfirmedCompleteLabel: true,
        locale: 'pl',
      );
      app.acceptScanResult(
        result,
        labelText: text,
        analyzedProfile: profile,
        analyzedUid: identity.currentUid,
      );
      expect(app.canCheckLabel(result.id), isTrue);
      expect(checkCalls, 0);
      await expectLater(app.checkLabel(result.id), throwsA(isA<ScanFailure>()));
      expect((await store.loadHistory()).single, result);

      expect(await app.checkLabel(result.id), isTrue);
      final updated = (await store.loadHistory()).single;
      expect(updated.id, result.id);
      expect(updated.status, ResultStatus.danger);
      expect(updated.matches.first, result.matches.first);
      expect(updated.matches, hasLength(2));
      expect(updated.matches.last.strength, MatchStrength.ambiguous);
      expect(updated.matches.last.evidence.sourceSpan, 'm1eko');
      expect(app.canCheckLabel(result.id), isFalse);
    },
  );

  test(
    'expired records and deleted accounts cannot return through device history',
    () async {
      await store.saveSetup(
        'test-user',
        SavedScanSetup(profile, consent, DateTime.now()),
      );
      final result = await LocalScanRepository(historyStore: store)
          .analyzeIngredients(
            text: 'Ingredients: milk.',
            source: ScanSource.manual,
            profile: profile,
            userConfirmedCompleteLabel: true,
            locale: 'en',
          );
      await store.saveResult(result.copyWith(expiresAt: DateTime.utc(2001)));
      expect(await store.loadHistory(), isEmpty);
      expect(await store.updateResult('test-user', result), isFalse);
      await store.clearAccount('test-user');
      expect(await store.loadSetup('test-user'), isNull);
      expect(await store.loadHistory(), isEmpty);
    },
  );

  test(
    'guest sign-in to an existing account erases the guest copy and loads the account',
    () async {
      final accountProfile = profile.copyWith(alias: 'Existing account');
      var signedIn = false;
      final transport = MockClient(
        (request) async => switch (request.url.path) {
          '/v1/profile' => jsonResponse(
            (signedIn ? accountProfile : profile).toJson(),
          ),
          '/v1/consents/2026-08' => jsonResponse(consent.toJson()),
          '/v1/scans' => jsonResponse([]),
          '/v1/label-corrections' => jsonResponse({'available': false}),
          _ => throw StateError('Unexpected request'),
        },
      );
      final app = AppViewModel(dependencies(transport));
      addTearDown(app.dispose);
      await app.initialize();
      expect(app.profile, profile);
      expect(await store.loadSetup('test-user'), isNotNull);

      await app.signInFromGuest(() async {
        signedIn = true;
        identity.changeUid('account-user');
      });
      expect(app.loadState, AppLoadState.loading);
      expect(app.profile, isNull);
      while (app.loadState == AppLoadState.loading) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(app.loadState, AppLoadState.ready);
      expect(app.profile, accountProfile);
      expect(await store.loadSetup('account-user'), isNotNull);
      identity.currentUid = 'test-user';
      expect(await store.loadSetup('test-user'), isNull);
    },
  );

  test('a failed guest sign-in keeps the guest session and its data', () async {
    final transport = MockClient(
      (request) async => switch (request.url.path) {
        '/v1/profile' => jsonResponse(profile.toJson()),
        '/v1/consents/2026-08' => jsonResponse(consent.toJson()),
        '/v1/scans' => jsonResponse([]),
        '/v1/label-corrections' => jsonResponse({'available': false}),
        _ => throw StateError('Unexpected request'),
      },
    );
    final app = AppViewModel(dependencies(transport));
    addTearDown(app.dispose);
    await app.initialize();
    await expectLater(
      app.signInFromGuest(() async => throw StateError('wrong password')),
      throwsStateError,
    );
    expect(app.loadState, AppLoadState.ready);
    expect(app.profile, profile);
    expect(await store.loadSetup('test-user'), isNotNull);
  });
}

class _Identity extends FakeAuthRepository implements AccountIdentity {
  final changes = StreamController<String?>.broadcast();

  @override
  String? currentUid = 'test-user';

  @override
  Stream<String?> get uidChanges => changes.stream;

  @override
  Future<void> signOut() async => changeUid(null);

  void changeUid(String? uid) {
    currentUid = uid;
    changes.add(uid);
  }
}
