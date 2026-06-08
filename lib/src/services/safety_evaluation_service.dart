import '../models/scan_models.dart';

class SafetyEvaluationService {
  SafetyEvaluationService({Set<String>? dangerIngredients})
    : _dangerIngredients =
          dangerIngredients ??
          <String>{'milk', 'peanut', 'peanuts', 'nuts', 'gluten', 'soy', 'egg'};

  final Set<String> _dangerIngredients;

  SafetyEvaluation evaluate(IngredientExtraction extraction) {
    for (final ingredient in extraction.mainIngredients) {
      if (_dangerIngredients.any(
        (danger) => ingredient.toLowerCase().contains(danger),
      )) {
        return SafetyEvaluation(
          level: SafetyLevel.danger,
          message:
              'Potential direct allergen found in main ingredients: $ingredient.',
        );
      }
    }

    if (extraction.traceIngredients.isNotEmpty) {
      return const SafetyEvaluation(
        level: SafetyLevel.warning,
        message: 'Possible cross-contamination or trace allergen risk detected.',
      );
    }

    return const SafetyEvaluation(
      level: SafetyLevel.safe,
      message: 'No configured high-risk ingredients detected in this scan.',
    );
  }
}
