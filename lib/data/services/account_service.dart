// ignore_for_file: prefer_initializing_formals, use_null_aware_elements

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../domain/repositories/repositories.dart';

class AccountService {
  AccountService({
    required String baseUrl,
    required AuthRepository authRepository,
    http.Client? client,
  }) : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _authRepository = authRepository,
       _client = client ?? http.Client();

  final String _baseUrl;
  final AuthRepository _authRepository;
  final http.Client _client;

  Future<String> exportAccount(String locale) async {
    final response = await _client
        .get(
          Uri.parse('$_baseUrl/v1/account/export'),
          headers: await _headers(locale),
        )
        .timeout(const Duration(seconds: 20));
    _ensureSuccess(response);
    final value = jsonDecode(utf8.decode(response.bodyBytes));
    return const JsonEncoder.withIndent('  ').convert(value);
  }

  Future<void> deleteAccount(String locale) async {
    final response = await _client
        .delete(
          Uri.parse('$_baseUrl/v1/account'),
          headers: await _headers(locale),
        )
        .timeout(const Duration(seconds: 20));
    _ensureSuccess(response);
  }

  Future<void> sendFeedback({
    required String scanId,
    required String category,
    required String comment,
    required String locale,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/v1/scans/$scanId/feedback'),
          headers: {
            ...await _headers(locale),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'category': category, 'comment': comment}),
        )
        .timeout(const Duration(seconds: 12));
    _ensureSuccess(response);
  }

  Future<Map<String, String>> _headers(String locale) async {
    final idToken = await _authRepository.idToken();
    final appCheck = await _authRepository.appCheckToken();
    return {
      'Accept': 'application/json',
      'Accept-Language': locale,
      'X-Client-Request-Id': const Uuid().v4(),
      if (idToken != null) 'Authorization': 'Bearer $idToken',
      if (appCheck != null) 'X-Firebase-AppCheck': appCheck,
    };
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AccountApiException(response.statusCode, response.body);
    }
  }
}

class AccountApiException implements Exception {
  const AccountApiException(this.statusCode, this.body);

  final int statusCode;
  final String body;

  @override
  String toString() => 'Account request failed ($statusCode).';
}
