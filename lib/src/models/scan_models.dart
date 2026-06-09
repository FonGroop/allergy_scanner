enum ScanSourceType { barcode, photo }

enum SafetyLevel { safe, warning, danger }

enum BarcodeLookupStatus { found, notFound, failed }

class IngredientExtraction {
  const IngredientExtraction({
    required this.mainIngredients,
    required this.traceIngredients,
    this.rawText,
  });

  final List<String> mainIngredients;
  final List<String> traceIngredients;
  final String? rawText;
}

class ScanContext {
  const ScanContext({
    required this.sourceType,
    required this.sourceLabel,
    this.productName,
  });

  final ScanSourceType sourceType;
  final String sourceLabel;
  final String? productName;
}

class SafetyEvaluation {
  const SafetyEvaluation({required this.level, required this.message});

  final SafetyLevel level;
  final String message;
}

class ScanResultData {
  const ScanResultData({
    required this.context,
    required this.extraction,
    required this.evaluation,
  });

  final ScanContext context;
  final IngredientExtraction extraction;
  final SafetyEvaluation evaluation;
}

class BarcodeLookupResult {
  const BarcodeLookupResult({
    required this.barcode,
    required this.status,
    required this.extraction,
    this.productName,
    this.message,
  });

  final String barcode;
  final BarcodeLookupStatus status;
  final String? productName;
  final IngredientExtraction extraction;
  final String? message;

  bool get isFound => status == BarcodeLookupStatus.found;
}
