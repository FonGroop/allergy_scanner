import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/scan_models.dart';

abstract class IngredientStructuringService {
  Future<IngredientExtraction> structure(String rawText);
}

class UnreadableIngredientsException implements Exception {
  const UnreadableIngredientsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LlmIngredientStructuringService implements IngredientStructuringService {
  LlmIngredientStructuringService({
    this.endpoint,
    this.apiKey,
    this.model = 'gpt-4.1',
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String? endpoint;
  final String? apiKey;
  final String model;
  final http.Client _client;

  @override
  Future<IngredientExtraction> structure(String rawText) async {
    if (_looksUnreadable(rawText)) {
      throw const UnreadableIngredientsException(
        'The label text looks too noisy to trust. Retake the photo or type the ingredients manually.',
      );
    }

    if (endpoint == null || endpoint!.isEmpty) {
      return _fallbackExtract(rawText);
    }

    final uri = Uri.parse(endpoint!);
    final isOpenAiCompatible =
        apiKey != null &&
        apiKey!.isNotEmpty &&
        (uri.host.contains('openai.com') || endpoint!.contains('/chat/completions'));

    final response = await _client.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        if (isOpenAiCompatible) 'Authorization': 'Bearer ' + apiKey!,
      },
      body: jsonEncode(
        isOpenAiCompatible
            ? {
                'model': model,
                'messages': [
                  {
                    'role': 'system',
                    'content':
                        'You clean OCR ingredient text. Return strict JSON with two arrays only: '
                            '{"main_ingredients": [...], "trace_ingredients": [...]}.\n'
                            'Main ingredients are the real ingredient list. Trace ingredients are only '
                            'items from warning phrases such as "may contain", "traces of", or '
                            '"produced in a facility that also processes".',
                  },
                  {'role': 'user', 'content': rawText},
                ],
                'response_format': {'type': 'json_object'},
              }
            : {
                'prompt': rawText,
                'system_prompt':
                    'Extract main_ingredients and trace_ingredients from OCR text and return JSON.',
                'response_format': {
                  'main_ingredients': 'string[]',
                  'trace_ingredients': 'string[]',
                },
              },
      ),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final dynamic jsonBody = jsonDecode(response.body);
      final parsed = _parseStructuredPayload(jsonBody);
      if (parsed != null) {
        return IngredientExtraction(
          mainIngredients: parsed.$1,
          traceIngredients: parsed.$2,
          rawText: rawText,
        );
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

  (List<String>, List<String>)? _parseStructuredPayload(dynamic jsonBody) {
    if (jsonBody is! Map<String, dynamic>) {
      return null;
    }

    Map<String, dynamic>? payload = jsonBody;

    final choices = jsonBody['choices'];
    if (choices is List<dynamic> && choices.isNotEmpty) {
      final firstChoice = choices.first;
      if (firstChoice is Map<String, dynamic>) {
        final content = firstChoice['message'];
        if (content is Map<String, dynamic>) {
          final rawContent = content['content'];
          if (rawContent is String && rawContent.trim().isNotEmpty) {
            final dynamic decoded = jsonDecode(rawContent);
            if (decoded is Map<String, dynamic>) {
              payload = decoded;
            }
          }
        }
      }
    }

    final main = (payload['main_ingredients'] as List<dynamic>? ?? const [])
        .map((item) => item.toString().trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();
    final traces = (payload['trace_ingredients'] as List<dynamic>? ?? const [])
        .map((item) => item.toString().trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();

    if (main.isEmpty && traces.isEmpty) {
      return null;
    }

    return (main, traces);
  }

  bool _looksUnreadable(String rawText) {
    final normalized = rawText.trim();
    if (normalized.isEmpty) {
      return true;
    }
    if (normalized.length < 8) {
      return true;
    }

    final letters = RegExp(r'[A-Za-zĄąĆćĘęŁłŃńÓóŚśŹźŻż]').allMatches(normalized).length;
    final ratio = letters / normalized.length;
    return ratio < 0.45;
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
