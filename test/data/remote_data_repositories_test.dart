import 'dart:async';
import 'dart:convert';

import 'package:allergy_scanner/data/repositories/profile_repositories.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/backend_client.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/models/scan_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/fakes.dart';

void main() {
  test(
    'profile and consent round-trip through authenticated API routes',
    () async {
      final saved = <String, Object?>{};
      final client = BackendClient(
        baseUrl: 'https://backend.test/',
        authRepository: _TokenAuth(),
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer user-token');
          expect(request.headers['X-Firebase-AppCheck'], 'app-check-token');
          expect(request.headers['X-Client-Request-Id'], isNotEmpty);
          expect(request.url.path, isNot(contains('users/')));
          switch (request.method) {
            case 'PUT':
              saved[request.url.path] = jsonDecode(request.body);
            case 'DELETE':
              saved.remove(request.url.path);
              return http.Response('', 204);
          }
          return http.Response(jsonEncode(saved[request.url.path]), 200);
        }),
      );
      final repository = RemoteProfileRepository(client: client);
      expect(await repository.loadPrimaryProfile(), isNull);
      expect(await repository.loadConsent(), isNull);
      const profile = SafetyProfile(
        subjectType: ProfileSubjectType.self,
        alias: 'Alice',
      );
      final consent = ConsentRecord(
        version: '2026-08',
        acceptedAt: DateTime.utc(2026, 9, 6),
        adultConfirmed: true,
        healthDataConsent: true,
      );
      await repository.saveConsent(consent);
      await repository.savePrimaryProfile(profile);
      // A new repository reads persisted data rather than its own local state.
      final reloaded = RemoteProfileRepository(client: client);
      expect(await reloaded.loadPrimaryProfile(), profile);
      expect(await reloaded.loadConsent(), consent);
      await repository.deletePrimaryProfile();
      expect(await reloaded.loadPrimaryProfile(), isNull);
    },
  );

  test(
    'history uses the API and bulk deletion is one server operation',
    () async {
      final methods = <String>[];
      final history = <ScanResult>[_scan('scan-1'), _scan('scan-2')];
      final store = RemoteScanResultStore(
        client: BackendClient(
          baseUrl: 'https://backend.test',
          authRepository: _TokenAuth(),
          client: MockClient((request) async {
            methods.add('${request.method} ${request.url.path}');
            if (request.method == 'DELETE') {
              if (request.url.path == '/v1/scans') {
                history.clear();
              } else {
                history.removeWhere(
                  (scan) => scan.id == request.url.pathSegments.last,
                );
              }
              return http.Response('', 204);
            }
            return http.Response(
              jsonEncode(history.map((scan) => scan.toJson()).toList()),
              200,
            );
          }),
        ),
      );
      await store.saveResult(_scan('server-already-saved'));
      expect(methods, isEmpty);
      expect((await store.loadHistory()).length, 2);
      await store.deleteScan('scan-1');
      expect((await store.loadHistory()).single.id, 'scan-2');
      await store.deleteAllScans();
      expect(await store.loadHistory(), isEmpty);
      expect(methods.where((value) => value == 'DELETE /v1/scans').length, 1);
    },
  );

  test('server errors propagate without falling back to local data', () async {
    final repository = RemoteProfileRepository(
      client: BackendClient(
        baseUrl: 'https://backend.test',
        authRepository: _TokenAuth(),
        client: MockClient(
          (_) async => http.Response('private server details', 401),
        ),
      ),
    );
    await expectLater(
      repository.loadPrimaryProfile(),
      throwsA(
        isA<ScanFailure>().having(
          (e) => e.kind,
          'kind',
          ScanFailureKind.authenticationFailed,
        ),
      ),
    );
  });

  test('timed-out authentication cannot send a delayed write', () async {
    final token = Completer<String?>();
    var requests = 0;
    final client = BackendClient(
      baseUrl: 'https://backend.test',
      authRepository: _DelayedAuth(token),
      timeout: const Duration(milliseconds: 10),
      client: MockClient((_) async {
        requests++;
        return http.Response('{}', 200);
      }),
    );
    await expectLater(
      client.request('PUT', '/v1/profile', body: {'alias': 'Alice'}),
      throwsA(isA<TimeoutException>()),
    );
    token.complete('late-token');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(requests, 0);
  });
}

class _TokenAuth extends FakeAuthRepository {
  @override
  Future<String?> idToken() async => 'user-token';
  @override
  Future<String?> appCheckToken() async => 'app-check-token';
}

class _DelayedAuth extends FakeAuthRepository {
  _DelayedAuth(this.token);
  final Completer<String?> token;
  @override
  Future<String?> idToken() => token.future;
}

ScanResult _scan(String id) => ScanResult(
  id: id,
  source: ScanSource.manual,
  status: ResultStatus.inconclusive,
  product: const ProductInfo(),
  evidence: const [],
  matches: const [],
  quality: const DataQuality(isComplete: false),
  createdAt: DateTime.utc(2026, 9, 6),
  expiresAt: DateTime.utc(2027, 9, 6),
);
