import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/device_scan_store.dart';
import 'package:allergy_scanner/data/repositories/history_sync.dart';
import 'package:allergy_scanner/data/repositories/profile_repositories.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/data/services/backend_client.dart';
import 'package:allergy_scanner/domain/catalog/ingredient_vocabulary.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/repositories/repositories.dart';
import 'package:allergy_scanner/ui/app_view_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

const _server = 'https://backend.test';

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
    alias: 'Me',
    restrictions: [IngredientVocabulary.byId('en:milk')!.restriction],
  );
  late _Server server;
  final directories = <Directory>[];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    server = _Server(profile, consent);
  });

  tearDown(() async {
    for (final directory in directories) {
      await deleteWhenIdle(directory);
    }
    directories.clear();
  });

  /// One phone signed in to the shared test account.
  Future<_Phone> phone() async {
    final directory = await Directory.systemTemp.createTemp('history-sync');
    directories.add(directory);
    final identity = _Identity();
    final store = DeviceScanStore(
      identity: identity,
      server: _server,
      directory: () async => directory,
    );
    final transport = MockClient(server.handle);
    final client = BackendClient(
      baseUrl: _server,
      authRepository: identity,
      client: transport,
    );
    final deps = AppDependencies(
      environment: const AppEnvironment(
        name: 'test',
        apiBaseUrl: _server,
        firebaseEnabled: true,
      ),
      authRepository: identity,
      profileRepository: RemoteProfileRepository(client: client),
      scanRepository: RemoteScanRepository(
        baseUrl: _server,
        authRepository: identity,
        historyStore: RemoteScanResultStore(client: client),
        client: transport,
      ),
      ocrService: FakeOcrService(),
      deviceData: store,
      historySync: HistorySync(device: store, client: client),
      localLabelRepository: LocalScanRepository(historyStore: store),
    );
    final app = AppViewModel(
      deps,
      syncInterval: const Duration(milliseconds: 20),
    );
    final result = _Phone(app, deps, store, directory);
    addTearDown(result.close);
    await app.initialize();
    return result;
  }

  test('a scan made offline uploads later and appears on the other phone '
      'without a refresh, and deletions travel both ways', () async {
    final first = await phone();
    final second = await phone();

    server.online = false;
    final scan = await first.scanLabel('Składniki: mleko, cukier.');
    expect(first.app.isPendingUpload(scan.id), isTrue);
    expect(first.app.history.single.id, scan.id);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(server.scans, isEmpty);

    server.online = true;
    await _eventually(() => server.scans.containsKey(scan.id));
    // The server marks it as evaluated on a phone; the app never shows that.
    expect(server.scans[scan.id]!['origin'], 'device');
    await _eventually(() => !first.app.isPendingUpload(scan.id));
    await _eventually(() => second.app.history.any((s) => s.id == scan.id));
    // Polls of an unchanged history get a 304 without the scans.
    await _eventually(() => server.notModified > 0);

    // Deleted on the second phone while offline: hidden there at once,
    // removed from the server later, then from the first phone's storage.
    server.online = false;
    await second.app.deleteScan(scan.id);
    expect(second.app.history, isEmpty);
    expect(server.scans, contains(scan.id));
    server.online = true;
    await _eventually(() => server.scans.isEmpty);
    await _eventually(() => first.app.history.isEmpty);
    await _eventually(() async => (await first.store.loadHistory()).isEmpty);
  });

  test('delete all clears the server and every phone', () async {
    final first = await phone();
    final second = await phone();
    await first.scanLabel('Składniki: mleko.');
    await first.scanLabel('Składniki: cukier.');
    await _eventually(() => second.app.history.length == 2);

    server.online = false;
    await expectLater(second.app.deleteAllScans(), throwsA(anything));
    expect(second.app.history, hasLength(2));

    server.online = true;
    await second.app.deleteAllScans();
    expect(second.app.history, isEmpty);
    expect(server.scans, isEmpty);
    await _eventually(() => first.app.history.isEmpty);
    expect(await first.store.loadHistory(), isEmpty);
  });

  test('scans saved before sync existed are uploaded once', () async {
    final first = await phone();
    server.online = false;
    final scan = await first.scanLabel('Składniki: mleko.');
    first.close();
    // Older versions kept no outbox.
    for (final file in first.directory.listSync(recursive: true)) {
      if (file.path.endsWith('/outbox')) file.deleteSync();
    }
    server.online = true;
    final reopened = AppViewModel(
      first.deps,
      syncInterval: const Duration(milliseconds: 20),
    );
    addTearDown(reopened.dispose);
    await reopened.initialize();
    await _eventually(() => server.scans.containsKey(scan.id));
    await _eventually(() => !reopened.isPendingUpload(scan.id));
    expect(server.uploads, 1);
  });

  test('a launch without internet shows the history last seen', () async {
    final first = await phone();
    final scan = await first.scanLabel('Składniki: mleko.');
    final second = await phone();
    await _eventually(() => second.app.history.any((s) => s.id == scan.id));
    second.close();

    server.online = false;
    final offline = AppViewModel(second.deps, syncInterval: Duration.zero);
    addTearDown(offline.dispose);
    await offline.initialize();
    expect(offline.history.single.id, scan.id);
    expect(offline.isPendingUpload(scan.id), isFalse);
  });

  test('the poll stops in the background and resumes in front', () async {
    final first = await phone();
    await _eventually(() => server.historyReads > 0);
    first.app.setForeground(false);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    final reads = server.historyReads;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(server.historyReads, reads);
    first.app.setForeground(true);
    await _eventually(() => server.historyReads > reads);
  });
}

Future<void> _eventually(FutureOr<bool> Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 3));
  while (!await condition()) {
    if (DateTime.now().isAfter(deadline)) fail('Condition was never met');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

class _Phone {
  _Phone(this.app, this.deps, this.store, this.directory);

  final AppViewModel app;
  final AppDependencies deps;
  final DeviceScanStore store;
  final Directory directory;
  var _closed = false;

  void close() {
    if (_closed) return;
    _closed = true;
    app.dispose();
  }

  Future<ScanResult> scanLabel(String text) async {
    final result = await deps.localLabelRepository!.analyzeIngredients(
      text: text,
      source: ScanSource.labelOcr,
      profile: app.profile!,
      userConfirmedCompleteLabel: true,
      locale: 'pl',
    );
    app.acceptScanResult(
      result,
      labelText: text,
      analyzedProfile: app.profile,
      analyzedUid: store.identity.currentUid,
    );
    return result;
  }
}

/// The API's history routes, shared by both phones.
class _Server {
  _Server(this.profile, this.consent);

  final SafetyProfile profile;
  final ConsentRecord consent;
  final scans = <String, Map<String, Object?>>{};
  var online = true;
  var version = 0;
  var notModified = 0;
  var historyReads = 0;
  var uploads = 0;

  String get etag => '"$version"';

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw const SocketException('offline');
    final path = request.url.path;
    if (request.method == 'GET' && path == '/v1/scans') {
      historyReads++;
      if (request.headers['If-None-Match'] == etag) {
        notModified++;
        return http.Response('', 304, headers: {'etag': etag});
      }
      final values = scans.values.toList()
        ..sort(
          (a, b) =>
              (b['createdAt'] as String).compareTo(a['createdAt'] as String),
        );
      return _json(values, etag: etag);
    }
    if (request.method == 'POST' && path == '/v1/scans/device') {
      uploads++;
      final body = jsonDecode(request.body) as Map<String, Object?>;
      for (final item in body['results'] as List) {
        final scan = item as Map<String, Object?>;
        scans[scan['id'] as String] = {...scan, 'origin': 'device'};
      }
      version++;
      return http.Response('', 204);
    }
    if (request.method == 'DELETE' && path == '/v1/scans') {
      scans.clear();
      version++;
      return http.Response('', 204);
    }
    if (request.method == 'DELETE' && path.startsWith('/v1/scans/')) {
      scans.remove(path.substring('/v1/scans/'.length));
      version++;
      return http.Response('', 204);
    }
    return switch (path) {
      '/v1/profile' => _json(profile.toJson()),
      '/v1/profiles' => _json([]),
      '/v1/consents/2026-08' => _json(consent.toJson()),
      _ => http.Response('', 404),
    };
  }

  http.Response _json(Object? value, {String? etag}) => http.Response(
    jsonEncode(value),
    200,
    headers: {'content-type': 'application/json; charset=utf-8', 'etag': ?etag},
  );
}

class _Identity extends FakeAuthRepository implements AccountIdentity {
  @override
  String? currentUid = 'test-user';

  @override
  Stream<String?> get uidChanges => const Stream.empty();
}
