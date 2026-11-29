// ignore_for_file: prefer_initializing_formals, use_null_aware_elements

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/allergy_models.dart';
import '../../domain/models/scan_failure.dart';
import '../../domain/repositories/repositories.dart';
import '../../domain/use_cases/evaluate_scan.dart';
import '../../domain/use_cases/parse_ingredient_text.dart';
import '../services/backend_client.dart';

class LocalScanRepository implements ScanRepository, ScanResultStore {
  LocalScanRepository({
    EvaluateScan? evaluator,
    ParseIngredientText? parser,
    ScanResultStore? historyStore,
  }) : _evaluator = evaluator ?? EvaluateScan(),
       _parser = parser ?? ParseIngredientText(),
       _historyStore = historyStore;

  static const _historyKey = 'scan_history_v1';
  final EvaluateScan _evaluator;
  final ParseIngredientText _parser;
  final ScanResultStore? _historyStore;

  @override
  Future<ScanResult> analyzeBarcode({
    required String barcode,
    required SafetyProfile profile,
    required String locale,
    List<CheckedPerson> household = const [],
  }) async {
    if (_historyStore != null) {
      throw const ScanFailure(ScanFailureKind.networkUnavailable);
    }
    final now = DateTime.now().toUtc();
    final result = ScanResult(
      id: const Uuid().v4(),
      source: ScanSource.barcode,
      status: ResultStatus.inconclusive,
      product: ProductInfo(barcode: barcode, source: 'Offline'),
      evidence: const [],
      matches: const [],
      quality: const DataQuality(
        isComplete: false,
        reasons: [DataQualityReason.offline],
      ),
      createdAt: now,
      expiresAt: now.add(const Duration(days: 365)),
      checkedFor: household,
    );
    await saveResult(result);
    return result;
  }

  @override
  Future<ScanResult> analyzeIngredients({
    required String text,
    required ScanSource source,
    required SafetyProfile profile,
    required bool userConfirmedCompleteLabel,
    required String locale,
    List<CheckedPerson> household = const [],
  }) async {
    final label = _parser.parse(text);
    final quality = DataQuality(
      isComplete: label.isReadable && userConfirmedCompleteLabel,
      userConfirmedCompleteLabel: userConfirmedCompleteLabel,
      reasons: [
        if (!label.isReadable) DataQualityReason.lowOcrQuality,
        if (!userConfirmedCompleteLabel)
          DataQualityReason.userDidNotConfirmCompleteness,
      ],
    );
    final result = _evaluator(
      profile: profile,
      source: source,
      evidence: label.evidence,
      quality: quality,
    ).copyWith(checkedFor: household);
    await saveResult(result);
    return result;
  }

  @override
  Future<List<ScanResult>> loadHistory() async {
    if (_historyStore case final store?) return store.loadHistory();
    final raw = (await SharedPreferences.getInstance()).getString(_historyKey);
    if (raw == null) return const [];
    final now = DateTime.now().toUtc();
    final values = (jsonDecode(raw) as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(ScanResult.fromJson)
        .where((scan) => scan.expiresAt.isAfter(now))
        .toList();
    values.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return values;
  }

  @override
  Future<void> saveResult(ScanResult result) async {
    if (_historyStore case final store?) return store.saveResult(result);
    final history = await loadHistory();
    await (await SharedPreferences.getInstance()).setString(
      _historyKey,
      jsonEncode([
        result.toJson(),
        ...history
            .where((scan) => scan.id != result.id)
            .map((scan) => scan.toJson()),
      ]),
    );
  }

  @override
  Future<void> deleteScan(String scanId) async {
    if (_historyStore case final store?) return store.deleteScan(scanId);
    final history = await loadHistory();
    await (await SharedPreferences.getInstance()).setString(
      _historyKey,
      jsonEncode(
        history
            .where((scan) => scan.id != scanId)
            .map((scan) => scan.toJson())
            .toList(),
      ),
    );
  }

  @override
  Future<void> deleteAllScans() async {
    if (_historyStore case final store?) return store.deleteAllScans();
    await (await SharedPreferences.getInstance()).remove(_historyKey);
  }
}

class RemoteScanRepository implements ScanRepository {
  RemoteScanRepository({
    required String baseUrl,
    required AuthRepository authRepository,
    required ScanResultStore historyStore,
    this.includeProfileInRequest = false,
    http.Client? client,
    this.httpTimeout = const Duration(seconds: 15),
    this.analysisTimeout = const Duration(seconds: 20),
    this.historyTimeout = const Duration(seconds: 5),
  }) : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _authRepository = authRepository,
       _historyStore = historyStore,
       _client = client ?? http.Client();

  final String _baseUrl;
  final AuthRepository _authRepository;
  final ScanResultStore _historyStore;
  final http.Client _client;
  final bool includeProfileInRequest;
  final Duration httpTimeout;
  final Duration analysisTimeout;
  final Duration historyTimeout;
  Future<void> _pendingHistoryWrite = Future.value();
  final Map<String, ScanResult> _unsavedResults = {};

  @override
  Future<ScanResult> analyzeBarcode({
    required String barcode,
    required SafetyProfile profile,
    required String locale,
    List<CheckedPerson> household = const [],
  }) => _post('/v1/scans/barcode', {
    'barcode': barcode,
    ..._profileFields(profile, household),
    if (includeProfileInRequest) 'profile': profile.toJson(),
  }, locale);

  @override
  Future<ScanResult> analyzeIngredients({
    required String text,
    required ScanSource source,
    required SafetyProfile profile,
    required bool userConfirmedCompleteLabel,
    required String locale,
    List<CheckedPerson> household = const [],
  }) => _post('/v1/scans/ingredients', {
    'text': text,
    'source': source.name,
    ..._profileFields(profile, household),
    if (includeProfileInRequest) 'profile': profile.toJson(),
    'userConfirmedCompleteLabel': userConfirmedCompleteLabel,
  }, locale);

  // A household scan names its saved profiles. A server without household
  // support ignores the list and checks the account owner, and the client
  // then completes the check from the returned evidence.
  Map<String, Object?> _profileFields(
    SafetyProfile profile,
    List<CheckedPerson> household,
  ) => household.isEmpty
      ? {'profileId': profile.id}
      : {
          'profileId': 'primary',
          'profileIds': [for (final person in household) person.id],
        };

  Future<ScanResult> _post(
    String path,
    Map<String, Object?> body,
    String locale,
  ) async {
    var active = true;
    Future<ScanResult> request() async {
      final headers = await _headers(locale);
      // A token provider can finish after the deadline. Do not then send an
      // analysis the user has already abandoned or retried.
      if (!active) throw TimeoutException('Analysis deadline');
      final response = await _client
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(httpTimeout);
      if (!active) throw TimeoutException('Analysis deadline');
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ScanFailure(
          response.statusCode == 401 || response.statusCode == 403
              ? ScanFailureKind.authenticationFailed
              : response.statusCode >= 500
              ? ScanFailureKind.networkUnavailable
              : ScanFailureKind.unexpectedFailure,
        );
      }
      return ScanResult.fromJson(
        jsonDecode(response.body) as Map<String, Object?>,
      );
    }

    try {
      final result = await request().timeout(analysisTimeout);
      _unsavedResults[result.id] = result;
      unawaited(_withHistory(_flushHistory));
      return result;
    } finally {
      active = false;
    }
  }

  Future<T> _withHistory<T>(Future<T> Function() action) {
    final operation = _pendingHistoryWrite.then((_) => action());
    // Serialize saves, retry reads and deletions, including after failures.
    _pendingHistoryWrite = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  Future<Map<String, String>> _headers(String locale) async {
    final idToken = await _authRepository.idToken();
    final appCheck = await _authRepository.appCheckToken();
    return {
      'Content-Type': 'application/json',
      'Accept-Language': locale,
      'X-Client-Request-Id': const Uuid().v4(),
      'Idempotency-Key': const Uuid().v4(),
      if (idToken != null) 'Authorization': 'Bearer $idToken',
      if (appCheck != null) 'X-Firebase-AppCheck': appCheck,
    };
  }

  @override
  Future<List<ScanResult>> loadHistory() => _withHistory(() async {
    await _flushHistory();
    if (_unsavedResults.isNotEmpty) {
      throw const ScanFailure(ScanFailureKind.networkUnavailable);
    }
    return _historyStore.loadHistory().timeout(historyTimeout);
  });

  Future<void> _flushHistory() async {
    for (final result in List.of(_unsavedResults.values)) {
      try {
        await _historyStore.saveResult(result).timeout(historyTimeout);
        _unsavedResults.remove(result.id);
      } catch (_) {
        // Retain for an explicit history retry; never discard a valid result.
        return;
      }
    }
  }

  @override
  Future<void> deleteScan(String scanId) => _withHistory(() async {
    _unsavedResults.remove(scanId);
    await _historyStore.deleteScan(scanId).timeout(historyTimeout);
  });

  @override
  Future<void> deleteAllScans() => _withHistory(() async {
    _unsavedResults.clear();
    await _historyStore.deleteAllScans().timeout(historyTimeout);
  });
}

class RemoteScanResultStore implements ScanResultStore {
  RemoteScanResultStore({required BackendClient client}) : _client = client;

  final BackendClient _client;

  @override
  Future<void> saveResult(ScanResult result) async {
    // Analysis returns only after PostgreSQL commits the server-owned result.
    // Do not upload a client-editable copy or delay displaying it with a read.
  }

  @override
  Future<List<ScanResult>> loadHistory() async {
    final data = await _client.request('GET', '/v1/scans') as List<Object?>;
    return data
        .map((value) => ScanResult.fromJson(value as Map<String, Object?>))
        .toList(growable: false);
  }

  @override
  Future<void> deleteScan(String scanId) async {
    await _client.request('DELETE', '/v1/scans/${Uri.encodeComponent(scanId)}');
  }

  @override
  Future<void> deleteAllScans() async {
    await _client.request('DELETE', '/v1/scans');
  }
}

class ScanApiException implements Exception {
  const ScanApiException(this.statusCode, this.body);
  final int statusCode;
  final String body;

  @override
  String toString() {
    try {
      final decoded = jsonDecode(body);
      if (decoded case {'detail': final Object detail}) {
        return detail.toString();
      }
    } catch (_) {
      // Fall back to a stable message when the server does not return JSON.
    }
    return 'Analysis request failed ($statusCode).';
  }
}
