import '../models/allergy_models.dart';

part 'ingredient_vocabulary.g.dart';

String normalizeIngredient(String value) {
  var normalized = value.toLowerCase();
  const accents = {
    'á': 'a',
    'ą': 'a',
    'ć': 'c',
    'ç': 'c',
    'ę': 'e',
    'ł': 'l',
    'ń': 'n',
    'ó': 'o',
    'ś': 's',
    'ź': 'z',
    'ż': 'z',
  };
  for (final entry in accents.entries) {
    normalized = normalized.replaceAll(entry.key, entry.value);
  }
  normalized = normalized.replaceAll(RegExp(r'(?<=[a-z])0(?=[a-z])'), 'o');
  return normalized
      .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
}

class IngredientTerm {
  const IngredientTerm({
    required this.id,
    required this.kind,
    required this.en,
    required this.pl,
    required this.aliases,
  });
  final String id;
  final RestrictionKind kind;
  final String en;
  final String pl;
  final List<String> aliases;

  Restriction get restriction =>
      Restriction(id: id, displayName: en, kind: kind, aliases: aliases);
  String name(String language) => language == 'pl' ? pl : en;
}

abstract final class IngredientVocabulary {
  static const all = _terms;
  static const typoProtectedWords = _typoProtectedWords;
  static IngredientTerm? byId(String id) {
    for (final term in all) {
      if (term.id == id) return term;
    }
    return null;
  }

  static IngredientTerm? byText(String text) {
    final normalized = normalizeIngredient(text);
    for (final term in all) {
      if (term.aliases.any(
        (alias) => normalizeIngredient(alias) == normalized,
      )) {
        return term;
      }
    }
    return null;
  }

  // Refresh old saved profiles without changing their IDs or user-entered names.
  static IngredientTerm? forRestriction(Restriction restriction) =>
      byId(restriction.id) ??
      (restriction.kind == RestrictionKind.customAvoid
          ? byText(restriction.displayName)
          : null);
}
