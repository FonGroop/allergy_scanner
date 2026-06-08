import 'dart:convert';

import 'package:http/http.dart' as http;

abstract class OcrService {
  Future<String> extractText(String imagePath);
}

class PaddleOcrVlService implements OcrService {
  PaddleOcrVlService({
    this.endpoint,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String? endpoint;
  final http.Client _client;

  @override
  Future<String> extractText(String imagePath) async {
    if (endpoint == null || endpoint!.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      return 'Ingredients: water, sugar, cocoa powder. May contain peanuts and milk.';
    }

    final response = await _client.post(
      Uri.parse(endpoint!),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'image_path': imagePath}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final dynamic jsonBody = jsonDecode(response.body);
      if (jsonBody is Map<String, dynamic>) {
        final text = jsonBody['text'] as String?;
        if (text != null && text.trim().isNotEmpty) {
          return text;
        }
      }
    }

    throw Exception('OCR extraction failed.');
  }
}
