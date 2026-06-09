import 'dart:convert';

import 'package:allergy_scanner/src/services/ingredient_structuring_service.dart';
import 'package:allergy_scanner/src/services/ocr_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('PaddleOcrVlService parsing', () {
    test('reads markdown text from layoutParsingResults', () {
      final text = PaddleOcrVlService.resolvedTextFromPayload({
        'result': {
          'layoutParsingResults': [
            {
              'markdown': {'text': '# Ingredients\n- sugar\n- milk'},
            },
          ],
        },
      });

      expect(text, 'Ingredients\nsugar\nmilk');
    });

    test('falls back to ocrResults and strips html artifacts', () {
      final text = PaddleOcrVlService.resolvedTextFromPayload({
        'result': {
          'ocrResults': [
            {'text': '<b>Ingredients:</b> water'},
            {'text': 'water'},
            {'text': 'salt'},
          ],
        },
      });

      expect(text, 'Ingredients: water\nsalt');
    });
  });

  group('LlmIngredientStructuringService', () {
    test('throws when API key is missing', () async {
      final service = LlmIngredientStructuringService(
        apiUrl: 'https://api.openai.com/v1/chat/completions',
        apiKey: '',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      expect(
        () => service.structure('Ingredients: water, sugar'),
        throwsA(isA<LlmException>()),
      );
    });

    test('parses strict JSON response and deduplicates output', () async {
      final service = LlmIngredientStructuringService(
        apiUrl: 'https://api.openai.com/v1/chat/completions',
        apiKey: 'test-key',
        client: MockClient((request) async {
          final authHeader =
              request.headers['Authorization'] ?? request.headers['authorization'];
          expect(authHeader, isNotNull);
          expect(authHeader, startsWith('Bearer '));
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['response_format'], isNotNull);
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {
                    'content': jsonEncode({
                      'main_ingredients': ['water', 'sugar', 'Sugar'],
                      'trace_ingredients': ['milk', 'milk'],
                    }),
                  },
                },
              ],
            }),
            200,
          );
        }),
      );

      final extraction = await service.structure(
        'Ingredients: water, sugar. May contain milk.',
      );

      expect(extraction.mainIngredients, ['water', 'sugar']);
      expect(extraction.traceIngredients, ['milk']);
    });
  });
}
