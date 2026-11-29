// Run through backend/scripts/compare_android_ocr.py to supply the public corpus.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:allergy_scanner/data/services/native_ocr_service.dart';
import 'package:allergy_scanner/domain/models/scan_failure.dart';
import 'package:allergy_scanner/domain/use_cases/prepare_ocr_text.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'read the public label photos on Android',
    (tester) async {
      expect(Platform.isAndroid, isTrue);
      final cases =
          jsonDecode(const String.fromEnvironment('OCR_CASES')) as List;
      final service = NativeOcrService();
      final readings = <String, Object?>{};
      final dir = await Directory.systemTemp.createTemp('label-benchmark');
      final crop = File('${dir.path}/label.png');
      final client = http.Client();
      try {
        for (final row in cases.cast<Map<String, dynamic>>()) {
          final response = await client
              .get(Uri.parse(row['url'] as String))
              .timeout(const Duration(seconds: 30));
          expect(response.statusCode, 200, reason: row['id'] as String);
          final bytes = response.bodyBytes;
          final digest = await Sha256().hash(bytes);
          expect(
            digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(),
            row['sha256'],
          );
          final codec = await ui.instantiateImageCodecWithSize(
            await ui.ImmutableBuffer.fromUint8List(bytes),
            getTargetSize: (w, h) => w >= h && w > 4096
                ? const ui.TargetImageSize(width: 4096)
                : h > 4096
                ? const ui.TargetImageSize(height: 4096)
                : const ui.TargetImageSize(),
          );
          try {
            final frame = await codec.getNextFrame();
            try {
              final png = (await frame.image.toByteData(
                format: ui.ImageByteFormat.png,
              ))!;
              await crop.writeAsBytes(
                png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
              );
            } finally {
              frame.image.dispose();
            }
          } finally {
            codec.dispose();
          }
          final timer = Stopwatch()..start();
          var raw = '';
          try {
            final doc = await service
                .recognize(crop.path)
                .timeout(const Duration(seconds: 30));
            expect(doc.engine, const String.fromEnvironment('EXPECTED_ENGINE'));
            raw = doc.fullText;
          } on ScanFailure catch (e) {
            if (e.kind != ScanFailureKind.unreadableImage) rethrow;
          }
          timer.stop();
          readings[row['id'] as String] = {
            'raw': raw,
            'reviewed': prepareOcrText(raw),
            'ms': timer.elapsedMilliseconds,
          };
        }
        binding.reportData = {'readings': readings};
      } finally {
        client.close();
        await dir.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 18)),
  );
}
