import 'dart:convert';
import 'dart:io';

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
    if (imagePath.trim().isEmpty) {
      throw Exception('No image selected.');
    }

    if (endpoint == null || endpoint!.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      return 'Ingredients: water, sugar, cocoa powder. May contain peanuts and milk.';
    }

    final imageFile = File(imagePath);
    final imageBytes = await imageFile.readAsBytes();

    final response = await _client.post(
      Uri.parse(endpoint!),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'image_path': imagePath,
        'image_base64': base64Encode(imageBytes),
        'file_name': imageFile.uri.pathSegments.isNotEmpty
            ? imageFile.uri.pathSegments.last
            : 'ingredients.jpg',
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final dynamic jsonBody = jsonDecode(response.body);
      if (jsonBody is Map<String, dynamic>) {
        final text = jsonBody['text'] as String?;
        if (text != null && text.trim().isNotEmpty) {
          return text;
        }
        final extractedText = jsonBody['extracted_text'] as String?;
        if (extractedText != null && extractedText.trim().isNotEmpty) {
          return extractedText;
        }
      }
    }

    throw Exception('OCR extraction failed.');
  }
}
