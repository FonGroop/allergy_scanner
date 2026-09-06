// ignore_for_file: prefer_initializing_formals, use_null_aware_elements

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../domain/models/allergy_models.dart';
import '../../domain/repositories/repositories.dart';

class ResolvedRestriction {
  const ResolvedRestriction({
    required this.restriction,
    required this.canonical,
  });

  final Restriction restriction;
  final bool canonical;
}

class RestrictionResolver {
  RestrictionResolver({
    required String baseUrl,
    required AuthRepository authRepository,
    http.Client? client,
  }) : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _authRepository = authRepository,
       _client = client ?? http.Client();

  final String _baseUrl;
  final AuthRepository _authRepository;
  final http.Client _client;

  Future<List<ResolvedRestriction>> resolve(String query, String locale) async {
    final idToken = await _authRepository.idToken();
    final appCheck = await _authRepository.appCheckToken();
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/v1/restrictions/resolve'),
          headers: {
            'Content-Type': 'application/json',
            'Accept-Language': locale,
            'X-Client-Request-Id': const Uuid().v4(),
            if (idToken != null) 'Authorization': 'Bearer $idToken',
            if (appCheck != null) 'X-Firebase-AppCheck': appCheck,
          },
          body: jsonEncode({'query': query, 'locale': locale}),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Restriction resolution failed (${response.statusCode}).',
      );
    }
    final body = jsonDecode(response.body) as List<Object?>;
    return body
        .map((value) {
          final item = value! as Map<String, Object?>;
          return ResolvedRestriction(
            restriction: Restriction.fromJson(
              item['restriction']! as Map<String, Object?>,
            ),
            canonical: item['canonical']! as bool,
          );
        })
        .toList(growable: false);
  }
}
