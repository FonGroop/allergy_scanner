import 'dart:io';
import 'dart:ui' as ui;

import 'package:allergy_scanner/data/services/native_ocr_service.dart';
import 'package:allergy_scanner/domain/models/scan_failure.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native OCR returns readable text from a large generated label', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawColor(Colors.white, BlendMode.src);
    final text = TextPainter(
      text: const TextSpan(
        text:
            'INGREDIENTS: MILK, SUGAR, SALT.\nMAY CONTAIN PEANUTS.\nSkładniki: mąka, sól.',
        style: TextStyle(color: Colors.black, fontSize: 140),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 3600);
    text.paint(canvas, const Offset(120, 180));
    final picture = recorder.endRecording();
    final image = await picture.toImage(4000, 2000);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final directory = await Directory.systemTemp.createTemp('ocr-regression-');
    final file = File('${directory.path}/label.png');
    try {
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      final document = await NativeOcrService()
          .recognize(file.path)
          .timeout(const Duration(seconds: 30));
      expect(document.fullText.toLowerCase(), contains('milk'));
      expect(document.fullText.toLowerCase(), contains('peanuts'));
      final normalized = document.fullText.toLowerCase();
      expect(normalized, contains('mąka'));
      expect(normalized, contains('sól'));
      if (Platform.isAndroid) {
        expect(
          document.engine,
          const String.fromEnvironment(
            'EXPECTED_ENGINE',
            defaultValue: 'ML Kit',
          ),
        );
      }
    } finally {
      text.dispose();
      picture.dispose();
      image.dispose();
      await directory.delete(recursive: true);
    }
  });

  testWidgets('native OCR reports missing images without hanging', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    await expectLater(
      NativeOcrService().recognize(''),
      throwsA(
        isA<ScanFailure>().having(
          (error) => error.kind,
          'kind',
          ScanFailureKind.unreadableImage,
        ),
      ),
    );
    await expectLater(
      NativeOcrService()
          .recognize('/missing/label.png')
          .timeout(const Duration(seconds: 30)),
      throwsException,
    );
  });
}
