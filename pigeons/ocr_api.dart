import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/data/services/generated/ocr_api.g.dart',
    dartOptions: DartOptions(),
    dartPackageName: 'allergy_scanner',
    swiftOut: 'ios/Runner/OcrApi.g.swift',
    swiftOptions: SwiftOptions(),
    kotlinOut:
        'android/app/src/main/kotlin/com/example/allergy_scanner/OcrApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.example.allergy_scanner'),
  ),
)
class OcrRequest {
  OcrRequest({required this.imagePath, required this.languages});

  String imagePath;
  List<String> languages;
}

class OcrResponse {
  OcrResponse({
    required this.fullText,
    required this.lines,
    required this.detectedLanguages,
    required this.engine,
    this.averageConfidence,
  });

  String fullText;
  List<String> lines;
  List<String> detectedLanguages;
  double? averageConfidence;
  String engine;
}

@HostApi()
abstract class NativeOcrApi {
  @async
  OcrResponse recognize(OcrRequest request);
}
