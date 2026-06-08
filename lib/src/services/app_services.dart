import 'barcode_lookup_service.dart';
import 'ingredient_structuring_service.dart';
import 'ocr_service.dart';
import 'safety_evaluation_service.dart';

class AppServices {
  const AppServices({
    required this.barcodeLookupService,
    required this.ocrService,
    required this.ingredientStructuringService,
    required this.safetyEvaluationService,
  });

  final BarcodeLookupService barcodeLookupService;
  final OcrService ocrService;
  final IngredientStructuringService ingredientStructuringService;
  final SafetyEvaluationService safetyEvaluationService;

  factory AppServices.defaultServices() {
    return AppServices(
      barcodeLookupService: DemoBarcodeLookupService(),
      ocrService: PaddleOcrVlService(
        endpoint: const String.fromEnvironment('PADDLE_OCR_ENDPOINT'),
      ),
      ingredientStructuringService: LlmIngredientStructuringService(
        endpoint: const String.fromEnvironment('LLM_EXTRACTION_ENDPOINT'),
      ),
      safetyEvaluationService: SafetyEvaluationService(),
    );
  }
}
