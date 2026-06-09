class IngredientsResult {
  const IngredientsResult({
    required this.mainIngredients,
    required this.traceIngredients,
  });

  final List<String> mainIngredients;
  final List<String> traceIngredients;

  factory IngredientsResult.fromJson(Map<String, dynamic> json) {
    return IngredientsResult(
      mainIngredients: _readStringList(json['main_ingredients']),
      traceIngredients: _readStringList(json['trace_ingredients']),
    );
  }

  static List<String> _readStringList(dynamic value) {
    final items = value as List<dynamic>? ?? const [];
    return items
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
}
