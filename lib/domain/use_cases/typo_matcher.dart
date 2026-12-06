import '../catalog/ingredient_vocabulary.dart';

/// Spelling candidates only: callers must present these as unconfirmed matches.
abstract final class TypoMatcher {
  static const _ocrVariants = {
    'egg': ['pasteurised eg', 'pasteurized eg'],
    'jaja': ['z6tkojaja'],
    'maka pszenna': ['makapsenna'],
    'soi': ['lecytyna z so', 'lecytyny z so'],
  };
  static const _traceOcrVariants = {
    'eggs': ['eqgs'],
    'gluten': ['aluten'],
    'jaja': ['jajai', 'jaa'],
    'milk': ['miltk'],
    'seler': ['sojgiseler'],
    'sezam': ['nasiona sezi'],
    'soje': ['soie', 'so je', 'sojgiseler'],
  };
  static final _protectedWords = {
    ...IngredientVocabulary.typoProtectedWords,
    for (final term in IngredientVocabulary.all)
      for (final alias in term.aliases)
        ...normalizeIngredient(alias).split(' '),
  };

  static bool oneEdit(String word, String target) {
    if (target.length >= 5 &&
        target.startsWith('o') &&
        word == '0${target.substring(1)}') {
      return true;
    }
    if (word == target ||
        !RegExp(r'^[a-z]+$').hasMatch(word) ||
        word.length < 4 ||
        target.length < 4 ||
        (word.length - target.length).abs() > 1) {
      return false;
    }
    var index = 0;
    while (index < word.length &&
        index < target.length &&
        word[index] == target[index]) {
      index++;
    }
    if (word.length == target.length) {
      if (index + 1 < word.length &&
          word[index] == target[index + 1] &&
          word[index + 1] == target[index] &&
          word.substring(index + 2) == target.substring(index + 2)) {
        return true;
      }
      return target.length >= 5 &&
          word[0] == target[0] &&
          word.substring(index + 1) == target.substring(index + 1);
    }
    if (target.length < 5) return false;
    return word.length < target.length
        ? word.substring(index) == target.substring(index + 1)
        : word.substring(index + 1) == target.substring(index);
  }

  /// Vocabulary terms one typo away from what a user typed; the user must pick one.
  static List<IngredientTerm> suggestions(String text) {
    final words = normalizeIngredient(text).split(' ');
    return [
      for (final term in IngredientVocabulary.all)
        if (term.aliases.any(
          (alias) =>
              _oneWordApart(words, normalizeIngredient(alias).split(' ')),
        ))
          term,
    ];
  }

  static bool _oneWordApart(List<String> words, List<String> target) {
    if (words.length != target.length) return false;
    final differences = [
      for (var i = 0; i < words.length; i++)
        if (words[i] != target[i]) (words[i], target[i]),
    ];
    return differences.length == 1 &&
        oneEdit(differences.single.$1, differences.single.$2);
  }

  static bool _negated(List<String> words, int start, int end) =>
      (start > 0 && {'without', 'no', 'bez'}.contains(words[start - 1])) ||
      (start > 1 &&
          {
            'free from',
            'nie zawiera',
          }.contains('${words[start - 2]} ${words[start - 1]}')) ||
      (end < words.length && words[end] == 'free');

  static bool matches(String text, List<String> aliases, {bool trace = false}) {
    final words = text.split(' ');
    final positions = <String, List<int>>{};
    final splitPositions = <String, List<int>>{};
    final letters = RegExp(r'^[a-z]+$');
    for (var start = 0; start < words.length; start++) {
      final word = words[start];
      positions.putIfAbsent(word, () => []).add(start);
      if (start + 1 < words.length &&
          letters.hasMatch(word) &&
          letters.hasMatch(words[start + 1]) &&
          !_protectedWords.contains(word) &&
          !_protectedWords.contains(words[start + 1])) {
        splitPositions
            .putIfAbsent(word + words[start + 1], () => [])
            .add(start);
      }
    }
    for (final alias in aliases.map(normalizeIngredient).toSet()) {
      final target = alias.split(' ');
      if (!target.every(letters.hasMatch)) continue;
      for (final variant in [
        ...?_ocrVariants[alias],
        if (trace) ...?_traceOcrVariants[alias],
      ]) {
        final parts = variant.split(' ');
        if ((positions[parts.first] ?? []).any((start) {
          final end = start + parts.length;
          return end <= words.length &&
              !_negated(words, start, end) &&
              words.sublist(start, end).join(' ') == variant;
        })) {
          return true;
        }
      }
      final candidates = <int>[if (target.length > 1) ...?positions[target[0]]];
      for (final entry in positions.entries) {
        if (!_protectedWords.contains(entry.key) &&
            oneEdit(entry.key, target[0])) {
          candidates.addAll(entry.value);
        }
      }
      for (final start in candidates) {
        final end = start + target.length;
        if (end <= words.length && !_negated(words, start, end)) {
          final differences = <(String, String)>[];
          for (var i = 0; i < target.length; i++) {
            if (words[start + i] != target[i]) {
              differences.add((words[start + i], target[i]));
            }
          }
          if (differences.length == 1) {
            final (word, expected) = differences.single;
            if (!_protectedWords.contains(word) && oneEdit(word, expected)) {
              return true;
            }
          }
        }
      }
      if (target.length > 1) {
        if ((positions[target.join()] ?? []).any(
          (i) => !_negated(words, i, i + 1),
        )) {
          return true;
        }
      } else if (alias.length >= 5) {
        if ((splitPositions[alias] ?? []).any(
          (i) => !_negated(words, i, i + 2),
        )) {
          return true;
        }
        final joined = 'ii$alias';
        if (trace &&
            !_protectedWords.contains(joined) &&
            (positions[joined] ?? []).any((i) => !_negated(words, i, i + 1))) {
          return true;
        }
      }
    }
    return false;
  }
}
