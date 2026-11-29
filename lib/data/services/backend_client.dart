import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../domain/models/scan_failure.dart';
import '../../domain/repositories/repositories.dart';

/// Authenticated transport for server-owned profile, consent, and history data.
class BackendClient {
  BackendClient({
    required String baseUrl,
    required this.authRepository,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  final String _baseUrl;
  final AuthRepository authRepository;
  final http.Client _client;
  final Duration timeout;

  Future<Object?> request(
    String method,
    String path, {
    Object? body,
    String locale = 'pl',
    Duration? deadline,
    Future<void>? cancelled,
    String contentType = 'application/json',
  }) async {
    final abort = Completer<void>();
    cancelled?.then((_) {
      if (!abort.isCompleted) abort.complete();
    });
    final auth = authRepository;
    final identity = auth is AccountIdentity ? auth as AccountIdentity : null;
    final owner = identity?.currentUid;
    Future<Object?> send() async {
      final token = await auth.idToken();
      final appCheck = await auth.appCheckToken();
      if (abort.isCompleted) throw TimeoutException('Backend request deadline');
      if (identity?.currentUid != owner) {
        throw const ScanFailure(ScanFailureKind.authenticationFailed);
      }
      final request = http.AbortableRequest(
        method,
        Uri.parse('$_baseUrl$path'),
        abortTrigger: abort.future,
      );
      request.headers.addAll({
        'Accept': 'application/json',
        'Content-Type': contentType,
        'Accept-Language': locale,
        'X-Client-Request-Id': const Uuid().v4(),
        'Authorization': ?(token == null ? null : 'Bearer $token'),
        'X-Firebase-AppCheck': ?appCheck,
      });
      if (body is Uint8List) {
        request.bodyBytes = body;
      } else if (body != null) {
        request.body = jsonEncode(body);
      }
      final response = await http.Response.fromStream(
        await _client.send(request),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ScanFailure(
          response.statusCode == 401 || response.statusCode == 403
              ? ScanFailureKind.authenticationFailed
              : response.statusCode >= 500
              ? ScanFailureKind.networkUnavailable
              : ScanFailureKind.unexpectedFailure,
        );
      }
      return response.body.isEmpty ? null : jsonDecode(response.body);
    }

    try {
      return await send().timeout(deadline ?? timeout);
    } finally {
      if (!abort.isCompleted) abort.complete();
    }
  }
}
