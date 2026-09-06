import '../../domain/models/allergy_models.dart';
import '../../domain/models/scan_failure.dart';
import '../../domain/repositories/repositories.dart';
import 'generated/ocr_api.g.dart' as pigeon;

class NativeOcrService implements OcrService {
  NativeOcrService({pigeon.NativeOcrApi? api})
    : _api = api ?? pigeon.NativeOcrApi();

  final pigeon.NativeOcrApi _api;

  @override
  Future<OcrDocument> recognize(String imagePath) async {
    if (imagePath.trim().isEmpty) {
      throw const ScanFailure(ScanFailureKind.unreadableImage);
    }
    final response = await _api.recognize(
      pigeon.OcrRequest(
        imagePath: imagePath,
        languages: const ['pl-PL', 'en-US'],
      ),
    );
    final text = response.fullText.trim();
    if (text.isEmpty) {
      throw const ScanFailure(ScanFailureKind.unreadableImage);
    }
    return OcrDocument(
      fullText: text,
      lines: response.lines,
      detectedLanguages: response.detectedLanguages,
      averageConfidence: response.averageConfidence,
      engine: response.engine,
    );
  }
}
