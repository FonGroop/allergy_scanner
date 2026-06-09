import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

abstract class OcrService {
  Future<String> extractText(String imagePath);
}

class OcrServiceException implements Exception {
  const OcrServiceException(this.message);

  final String message;

  @override
  String toString() => 'OcrServiceException: $message';
}

class PaddleOcrVlService implements OcrService {
  static const String _defaultEngineName = 'PaddleOCR API';
  static const String _baseUrl = String.fromEnvironment(
    'PADDLE_OCR_ENDPOINT',
    defaultValue: '',
  );
  static const String _token = String.fromEnvironment(
    'PADDLE_OCR_API_KEY',
    defaultValue: '',
  );
  static const int _timeoutSeconds = int.fromEnvironment(
    'PADDLE_OCR_TIMEOUT_SECONDS',
    defaultValue: 200,
  );

  PaddleOcrVlService({
    http.Client? client,
    String? endpoint,
    String? baseUrl,
    String? token,
    int? timeoutSeconds,
  }) : _client = client ?? http.Client(),
       _resolvedBaseUrl = _firstNonEmpty([endpoint, baseUrl, _baseUrl]),
       _resolvedToken = _firstNonEmpty([token, _token]),
       _timeout = timeoutSeconds ?? _timeoutSeconds;

  final http.Client _client;
  final String _resolvedBaseUrl;
  final String _resolvedToken;
  final int _timeout;

  static String _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return '';
  }

  String get engineName => _defaultEngineName;

  bool get isConfigured => _resolvedBaseUrl.isNotEmpty;

  String get configurationHelp =>
      'Run Flutter with '
      '--dart-define=PADDLE_OCR_ENDPOINT=https://<host>/layout-parsing '
      '[--dart-define=PADDLE_OCR_API_KEY=<token>]';

  @override
  Future<String> extractText(String imagePath) async {
    if (imagePath.trim().isEmpty) {
      throw const OcrServiceException('No image selected.');
    }
    final imageBytes = await File(imagePath).readAsBytes();
    return extractTextFromBytes(imageBytes);
  }

  Future<String> extractTextFromBytes(Uint8List imageBytes) async {
    if (_resolvedBaseUrl.isEmpty) {
      throw const OcrServiceException(
        'PaddleOCR API is not configured. Set PADDLE_OCR_ENDPOINT.',
      );
    }
    return _postLayoutParsing(imageBytes);
  }

  Future<String> _postLayoutParsing(Uint8List imageBytes) async {
    final uri = Uri.parse(_resolvedBaseUrl);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_resolvedToken.isNotEmpty) 'Authorization': 'token $_resolvedToken',
    };

    // Encode the image bytes and build the request body in a background
    // isolate so that base64 encoding and JSON serialization of a large
    // camera image do not block the UI thread and cause frame drops.
    // The body is built once outside the retry loop since it is constant
    // across retries.
    final body = await Isolate.run<String>(
      () => jsonEncode({
        'file': base64Encode(imageBytes),
        'fileType': 1,
        'useDocOrientationClassify': true,
        'useDocUnwarping': false,
        'useLayoutDetection': false,
        'useChartRecognition': false,
        'repetitionPenalty': 1.05,
      }),
    );

    const maxRetries = 3;
    Object? lastError;
    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final response = await _client
            .post(uri, headers: headers, body: body)
            .timeout(Duration(seconds: _timeout));

        if (response.statusCode == 429) {
          if (attempt < maxRetries) {
            await Future<void>.delayed(Duration(seconds: 2 << attempt));
            continue;
          }
          throw OcrServiceException(
            'PaddleOCR API rate limit (429): ${response.body}',
          );
        }

        if (response.statusCode != HttpStatus.ok) {
          throw OcrServiceException(
            'PaddleOCR API error ${response.statusCode}: ${response.body}',
          );
        }

        final payload = jsonDecode(response.body);
        if (payload is! Map<String, dynamic>) {
          throw const OcrServiceException(
            'PaddleOCR API returned an invalid response.',
          );
        }

        final errorCode = payload['errorCode'] as int?;
        if (errorCode != null && errorCode != 0) {
          throw OcrServiceException(
            'PaddleOCR API error: ${payload['errorMsg'] ?? errorCode}',
          );
        }

        final resolved = resolvedTextFromPayload(payload);
        if (resolved.trim().isEmpty) {
          throw const OcrServiceException(
            'PaddleOCR API returned no readable text.',
          );
        }
        return resolved;
      } on SocketException catch (error) {
        lastError = error;
      } on TlsException catch (error) {
        lastError = error;
      } on http.ClientException catch (error) {
        lastError = error;
      }

      if (attempt < maxRetries) {
        await Future<void>.delayed(Duration(seconds: 2 << attempt));
      }
    }

    throw OcrServiceException(
      'PaddleOCR API: max retries exceeded. Last error: $lastError',
    );
  }

  static String resolvedTextFromPayload(Map<String, dynamic> payload) {
    final result = payload['result'];
    if (result is Map<String, dynamic>) {
      final layoutResults = result['layoutParsingResults'];
      if (layoutResults is List && layoutResults.isNotEmpty) {
        final markdownParts = <String>[];
        for (final item in layoutResults) {
          if (item is! Map<String, dynamic>) {
            continue;
          }
          final markdown = item['markdown'];
          if (markdown is Map<String, dynamic>) {
            final text = (markdown['text'] as String? ?? '').trim();
            if (text.isNotEmpty) {
              markdownParts.add(text);
            }
          }
        }
        if (markdownParts.isNotEmpty) {
          return markdownToPlainText(markdownParts.join('\n'));
        }

        final elementParts = <String>[];
        for (final item in layoutResults) {
          if (item is! Map<String, dynamic>) {
            continue;
          }
          final elements = item['layoutElements'];
          if (elements is! List) {
            continue;
          }
          for (final element in elements) {
            if (element is! Map<String, dynamic>) {
              continue;
            }
            final text = (element['text'] as String? ?? '').trim();
            if (text.isNotEmpty) {
              elementParts.add(text);
            }
          }
        }
        if (elementParts.isNotEmpty) {
          return sanitizeExtractedText(elementParts.join('\n'));
        }
      }

      final ocrResults = result['ocrResults'];
      if (ocrResults is List && ocrResults.isNotEmpty) {
        final ocrParts = <String>[];
        for (final item in ocrResults) {
          if (item is Map<String, dynamic>) {
            final text = (item['text'] as String? ?? '').trim();
            if (text.isNotEmpty) {
              ocrParts.add(text);
            }
          } else if (item is String && item.trim().isNotEmpty) {
            ocrParts.add(item.trim());
          }
        }
        if (ocrParts.isNotEmpty) {
          return sanitizeExtractedText(ocrParts.join('\n'));
        }
      }
    }

    final text = (payload['text'] as String? ?? '').trim();
    if (text.isNotEmpty) {
      return sanitizeExtractedText(text);
    }
    final markdown = (payload['markdown'] as String? ?? '').trim();
    return markdownToPlainText(markdown);
  }

  static String markdownToPlainText(String markdown) {
    if (markdown.trim().isEmpty) {
      return '';
    }

    final imageNormalized = markdown.replaceAll(
      RegExp(r'!\[[^\]]*\]\([^)]+\)'),
      ' ',
    );
    final linkNormalized = imageNormalized.replaceAllMapped(
      RegExp(r'\[([^\]]+)\]\(([^)]+)\)'),
      (match) => match.group(1) ?? '',
    );

    final cleanedLines = linkNormalized
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((line) {
          var normalized = line.trim();
          normalized = normalized.replaceAll(RegExp(r'^#{1,6}\s*'), '');
          normalized = normalized.replaceAll(
            RegExp(r'^\s*([-*+]|\d+[.)])\s+'),
            '',
          );
          normalized = normalized.replaceAll(RegExp(r'^\s*>\s*'), '');
          normalized = normalized.replaceAll('`', '');
          normalized = normalized.replaceAll('|', ' ');
          normalized = normalized.replaceAll('**', '');
          normalized = normalized.replaceAll('__', '');
          normalized = normalized.replaceAll('*', '');
          normalized = normalized.replaceAll('_', '');
          normalized = normalized.replaceAll(RegExp(r'\s+'), ' ');
          return normalized.trim();
        })
        .where((line) => line.isNotEmpty)
        .toList();

    return sanitizeExtractedText(cleanedLines.join('\n'));
  }

  static String sanitizeExtractedText(String text) {
    if (text.trim().isEmpty) {
      return '';
    }

    final decoded = _decodeHtmlEntities(text);
    final withoutMarkdownImages = decoded.replaceAll(
      RegExp(r'!\[[^\]]*\]\([^)]+\)'),
      ' ',
    );
    final withoutHtmlImages = withoutMarkdownImages.replaceAll(
      RegExp(r'<img\b[^>]*>', caseSensitive: false),
      ' ',
    );
    final withoutHtmlTags = withoutHtmlImages.replaceAll(RegExp(r'</?[^>]+>'), ' ');

    final lines = withoutHtmlTags.replaceAll('\r\n', '\n').split('\n');
    final keptLines = <String>[];
    var previousComparable = '';

    for (final rawLine in lines) {
      final line = rawLine.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (line.isEmpty || _isArtifactOnlyLine(line)) {
        continue;
      }
      final comparable = _normalizedForComparison(line);
      if (comparable.isEmpty) {
        continue;
      }
      if (_isNearDuplicate(previousComparable, comparable)) {
        continue;
      }
      keptLines.add(line);
      previousComparable = comparable;
    }

    return keptLines.join('\n').trim();
  }

  static String _decodeHtmlEntities(String value) {
    return value
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#34;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAll('\u2039', '<')
        .replaceAll('\u203A', '>');
  }

  static bool _isArtifactOnlyLine(String line) {
    final noQuotes = line.replaceAll(RegExp(r'["\u201C\u201D]'), '').trim();
    if (noQuotes.isEmpty) {
      return true;
    }
    if (RegExp(r'^\d{8,}$').hasMatch(noQuotes)) {
      return true;
    }
    if (RegExp(r'^[<>{}\[\]\\|=:/;.,+\-]+$').hasMatch(noQuotes)) {
      return true;
    }
    return false;
  }

  static String _normalizedForComparison(String line) {
    return line
        .toLowerCase()
        .replaceAll(
          RegExp(
            r'[^a-z0-9\u0105\u0107\u0119\u0142\u0144\u00f3\u015b\u017a\u017c ]',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool _isNearDuplicate(String previous, String current) {
    if (previous.isEmpty || current.isEmpty) {
      return false;
    }
    if (previous == current) {
      return true;
    }
    final shorterLength = previous.length < current.length
        ? previous.length
        : current.length;
    final longerLength = previous.length >= current.length
        ? previous.length
        : current.length;
    if (shorterLength < 48) {
      return false;
    }
    final overlapRatio = shorterLength / longerLength;
    if (overlapRatio < 0.92) {
      return false;
    }
    return previous.contains(current) || current.contains(previous);
  }
}
