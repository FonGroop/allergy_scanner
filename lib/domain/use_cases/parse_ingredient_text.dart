import '../models/allergy_models.dart';

class ParseIngredientText {
  static final RegExp _traceMarker = RegExp(
    r'(może zawierać|moze zawierac|śladowe ilości|sladowe ilosci|may contain|traces of|produced in a facility)',
    caseSensitive: false,
  );

  List<IngredientEvidence> call(String rawText) {
    final normalized = rawText.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return const [];

    final match = _traceMarker.firstMatch(normalized);
    final mainText = match == null
        ? normalized
        : normalized.substring(0, match.start);
    final traceText = match == null ? '' : normalized.substring(match.end);

    return [
      ..._split(mainText, EvidenceLocation.mainIngredient),
      ..._split(traceText, EvidenceLocation.traceStatement),
    ];
  }

  List<IngredientEvidence> _split(String text, EvidenceLocation location) {
    final cleaned = text.replaceFirst(
      RegExp(
        r'^\s*(ingredients|ingredient list|składniki|skład)\s*[:\-]?\s*',
        caseSensitive: false,
      ),
      '',
    );
    return cleaned
        .split(RegExp(r'[,;\n]+'))
        .map((item) => item.trim().replaceAll(RegExp(r'^[.:\-]+|[.:\-]+$'), ''))
        .where((item) => item.length >= 2)
        .map(
          (item) => IngredientEvidence(
            text: item,
            location: location,
            sourceSpan: item,
          ),
        )
        .toList(growable: false);
  }
}
