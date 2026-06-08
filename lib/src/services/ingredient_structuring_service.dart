import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/scan_models.dart';

abstract class IngredientStructuringService {
  Future<IngredientExtraction> structure(String rawText);
}

class LlmIngredientStructuringService implements IngredientStructuringService {
  LlmIngredientStructuringService({
    this.endpoint,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String? endpoint;
  final http.Client _client;

  @override
  Future<IngredientExtraction> structure(String rawText) async {
    if (endpoint == null || endpoint!.isEmpty) {
      return _fallbackExtract(rawText);
    }

    final response = await _client.post(
      Uri.parse(endpoint!),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'prompt': rawText,
        'response_format': {
          'main_ingredients': 'string[]',
          'trace_ingredients': 'string[]',
        },
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final dynamic jsonBody = jsonDecode(response.body);
      if (jsonBody is Map<String, dynamic>) {
        final main = (jsonBody['main_ingredients'] as List<dynamic>? ?? const [])
            .map((item) => item.toString().trim())
            .where((item) => item.isNotEmpty)
            .toList();
        final traces =
            (jsonBody['trace_ingredients'] as List<dynamic>? ?? const [])
                .map((item) => item.toString().trim())
                .where((item) => item.isNotEmpty)
                .toList();
        if (main.isNotEmpty || traces.isNotEmpty) {
          return IngredientExtraction(
            mainIngredients: main,
            traceIngredients: traces,
            rawText: rawText,
          );
        }
      }
    }

    return _fallbackExtract(rawText);
  }

  IngredientExtraction _fallbackExtract(String rawText) {
    final normalized = rawText.replaceAll('\n', ' ');

    final traceMatches = RegExp(
      r'(may contain|traces of|produced in a facility that also processes)\s*([^.;]+)',
      caseSensitive: false,
    ).allMatches(normalized);

    final traceIngredients = <String>[];
    for (final match in traceMatches) {
      final group = match.group(2) ?? '';
      traceIngredients.addAll(_splitIngredients(group));
    }

    final mainSection = RegExp(
      r'ingredients?\s*:\s*([^.;]+)',
      caseSensitive: false,
    ).firstMatch(normalized);

    final mainIngredients = _splitIngredients(
      mainSection?.group(1) ?? normalized,
    );

    final cleanedMain = mainIngredients
        .where(
          (ingredient) =>
              traceIngredients.every(
                (trace) => trace.toLowerCase() != ingredient.toLowerCase(),
              ),
        )
        .toList();

    return IngredientExtraction(
      mainIngredients: cleanedMain,
      traceIngredients: traceIngredients,
      rawText: rawText,
    );
  }

  List<String> _splitIngredients(String value) {
    return value
        .split(RegExp(r',|;| and '))
        .map((item) => item.trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();
  }
}
