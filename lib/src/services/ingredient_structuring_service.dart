import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/ingredients_result.dart';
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
  static const String _defaultApiUrl = String.fromEnvironment(
    'LLM_API_URL',
    defaultValue: 'https://api.openai.com/v1/chat/completions',
  );
  static const String _defaultModel = String.fromEnvironment(
    'LLM_MODEL',
    defaultValue: 'gpt-4.1',
  );
  static const String _defaultApiKey = String.fromEnvironment(
    'LLM_API_KEY',
    defaultValue: String.fromEnvironment('OPENAI_API_KEY', defaultValue: ''),
  );
  static const String _systemPrompt = '''
You are a highly deterministic and strict food ingredient label analyzer.

Your goal is to extract ingredients from noisy OCR text and split them into
"main_ingredients" and "trace_ingredients".

Output contract:
- Return ONLY valid JSON.
- The JSON object MUST contain exactly: "main_ingredients", "trace_ingredients".
- Both values MUST be arrays of strings.
- No markdown, explanations, or extra keys.

Extraction rules:
- Prefer the explicit ingredient section that starts with markers like:
  "Składniki", "Skład:", "Ingredients", "Ingredient list".
- If such a marker exists, ignore product names, slogans, serving info, and
  packaging text outside the ingredient section.
- If no marker exists, infer the ingredient list from ingredient-like comma/
  semicolon/parenthesis sequences and ignore marketing text.
- Keep ingredient hierarchy details:
  - include parent category terms (e.g., "emulgator", "substancje spulchniające")
  - include nested sub-ingredients from parentheses/after ":" as separate items
    (e.g., "lecytyny sojowe", "e500", "e503").
- Split merged ingredient enumerations into separate normalized ingredients
  without losing meaning.
- Remove percentages and non-ingredient quantity tokens.
- Preserve original language.
- ONLY fix obvious OCR typos when confidence is high.
- NEVER invent ingredients not supported by text.
- "trace_ingredients" MUST contain ONLY cross-contamination warning items from
  phrases like "może zawierać", "śladowe ilości", "may contain", "traces of",
  "wyprodukowano w zakładzie...".
- If there is no cross-contamination warning, return [] for "trace_ingredients".

Determinism rules:
- Keep stable ordering based on first appearance in source text.
- Avoid duplicates (case-insensitive and punctuation-insensitive dedupe).
''';

  LlmIngredientStructuringService({
    String? endpoint,
    String? apiUrl,
    String? apiKey,
    String? model,
    http.Client? client,
  }) : _client = client ?? http.Client(),
       _apiUrl = _firstNonEmpty([endpoint, apiUrl, _defaultApiUrl]),
       _apiKey = _firstNonEmpty([apiKey, _defaultApiKey]),
       _model = _firstNonEmpty([model, _defaultModel]);

  final http.Client _client;
  final String _apiUrl;
  final String _apiKey;
  final String _model;

  static String _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return '';
  }

  @override
  Future<IngredientExtraction> structure(String rawText) async {
    final normalizedText = rawText.trim();
    if (normalizedText.isEmpty) {
      throw const UnreadableIngredientsException(
        'No OCR text was detected. Retake the photo or type ingredients manually.',
      );
    }
    if (_looksUnreadable(rawText)) {
      throw const UnreadableIngredientsException(
        'The label text looks too noisy to trust. Retake the photo or type the ingredients manually.',
      );
    }

    if (_apiKey.isEmpty) {
      throw const LlmException(
        'LLM API key not set. Run with --dart-define=LLM_API_KEY=<your-key>.',
      );
    }

    final uri = Uri.parse(_apiUrl);
    final requestBody = jsonEncode({
      'model': _model,
      'response_format': {
        'type': 'json_schema',
        'json_schema': {
          'name': 'ingredients_extraction',
          'strict': true,
          'schema': {
            'type': 'object',
            'properties': {
              'main_ingredients': {
                'type': 'array',
                'items': {'type': 'string'},
              },
              'trace_ingredients': {
                'type': 'array',
                'items': {'type': 'string'},
              },
            },
            'required': ['main_ingredients', 'trace_ingredients'],
            'additionalProperties': false,
          },
        },
      },
      'messages': [
        {'role': 'system', 'content': _systemPrompt},
        {'role': 'user', 'content': normalizedText},
      ],
      'temperature': 0.0,
      'top_p': 0.1,
      'seed': 42,
    });
    final response = await _client.post(
      uri,
      headers: {
        'Authorization': _authorizationHeaderValue(),
        'Content-Type': 'application/json',
      },
      body: requestBody,
    );

    if (response.statusCode != 200) {
      throw LlmException('LLM API error ${response.statusCode}: ${response.body}');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List?;
    final firstChoice =
        (choices != null && choices.isNotEmpty) ? choices.first : null;
    final content =
        (firstChoice?['message'] as Map<String, dynamic>?)?['content']
            as String?;
    if (content == null || content.isEmpty) {
      throw const LlmException('Empty response from LLM API.');
    }

    try {
      final json = jsonDecode(content) as Map<String, dynamic>;
      final result = IngredientsResult.fromJson(json);
      return IngredientExtraction(
        mainIngredients: _normalizeIngredients(result.mainIngredients),
        traceIngredients: _normalizeIngredients(result.traceIngredients),
        rawText: normalizedText,
      );
    } catch (_) {
      throw LlmException('Failed to parse LLM JSON response: $content');
    }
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

  List<String> _normalizeIngredients(List<String> values) {
    final seen = <String>{};
    final normalized = <String>[];
    for (final value in values) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      final fingerprint = trimmed
          .toLowerCase()
          .replaceAll(
            RegExp(
              r'[^a-z0-9ąćęłńóśźż ]',
              caseSensitive: false,
            ),
            ' ',
          )
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (fingerprint.isEmpty || seen.contains(fingerprint)) {
        continue;
      }
      seen.add(fingerprint);
      normalized.add(trimmed);
    }
    return normalized;
  }

  String _authorizationHeaderValue() {
    const bearer = 'Bearer';
    return '$bearer $_apiKey';
  }
}

class LlmException implements Exception {
  const LlmException(this.message);

  final String message;

  @override
  String toString() => 'LlmException: $message';
}
