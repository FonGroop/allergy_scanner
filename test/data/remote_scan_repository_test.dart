import 'dart:convert';

import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/repositories/repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/fakes.dart';

void main() {
  test('local backend requests include the local safety profile', () async {
    Map<String, Object?>? requestBody;
    final client = MockClient((request) async {
      requestBody = jsonDecode(request.body) as Map<String, Object?>;
      return http.Response(jsonEncode(_result().toJson()), 200);
    });
    final repository = RemoteScanRepository(
      baseUrl: 'http://backend.test',
      authRepository: FakeAuthRepository(),
      historyStore: _MemoryScanStore(),
      includeProfileInRequest: true,
      client: client,
    );

    await repository.analyzeIngredients(
      text: 'Ingredients: milk.',
      source: ScanSource.manual,
      profile: _profile,
      userConfirmedCompleteLabel: true,
      locale: 'en',
    );

    expect(requestBody!['profileId'], 'primary');
    expect(requestBody!['profile'], isA<Map<String, Object?>>());
    final profile = requestBody!['profile']! as Map<String, Object?>;
    expect(profile['alias'], 'Me');
  });

  test(
    'production requests do not copy health profiles into the payload',
    () async {
      Map<String, Object?>? requestBody;
      final client = MockClient((request) async {
        requestBody = jsonDecode(request.body) as Map<String, Object?>;
        return http.Response(jsonEncode(_result().toJson()), 200);
      });
      final repository = RemoteScanRepository(
        baseUrl: 'https://backend.test',
        authRepository: FakeAuthRepository(),
        historyStore: _MemoryScanStore(),
        client: client,
      );

      await repository.analyzeBarcode(
        barcode: '5901234123457',
        profile: _profile,
        locale: 'en',
      );

      expect(requestBody!.containsKey('profile'), isFalse);
    },
  );
}

const _profile = SafetyProfile(
  alias: 'Me',
  subjectType: ProfileSubjectType.self,
  restrictions: [],
);

ScanResult _result() {
  final now = DateTime.utc(2026, 8, 28);
  return ScanResult(
    id: 'scan-1',
    source: ScanSource.manual,
    status: ResultStatus.noConflictDetected,
    product: const ProductInfo(source: 'Test'),
    evidence: const [],
    matches: const [],
    quality: const DataQuality(isComplete: true),
    createdAt: now,
    expiresAt: now.add(const Duration(days: 365)),
  );
}

class _MemoryScanStore implements ScanResultStore {
  final List<ScanResult> results = [];

  @override
  Future<void> deleteAllScans() async => results.clear();

  @override
  Future<void> deleteScan(String scanId) async {
    results.removeWhere((result) => result.id == scanId);
  }

  @override
  Future<List<ScanResult>> loadHistory() async => List.of(results);

  @override
  Future<void> saveResult(ScanResult result) async => results.add(result);
}
