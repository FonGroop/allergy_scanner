import '../catalog/ingredient_vocabulary.dart';

final _words = {
  for (final term in IngredientVocabulary.all)
    for (final alias in term.aliases) ...normalizeIngredient(alias).split(' '),
};
final _wrappedWord = RegExp(
  r'(\p{L}+)[-\u00ad][ \t]*\n[ \t]*(\p{L}+)',
  unicode: true,
);
final _wordWithZero = RegExp(r'[\p{L}\p{N}_]+', unicode: true);
final _internalZero = RegExp(r'(?<=\p{L})0(?=\p{L})', unicode: true);
final _horizontalSpace = RegExp(r'[ \t\u00a0\u202f]+');

/// Prepare only new camera/gallery text. Keep section boundaries, uncertain
/// spellings, punctuation and numeric quantities available for review.
String prepareOcrText(String raw) {
  var text = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  const ligatures = {'ﬀ': 'ff', 'ﬁ': 'fi', 'ﬂ': 'fl', 'ﬃ': 'ffi', 'ﬄ': 'ffl'};
  for (final entry in ligatures.entries) {
    text = text.replaceAll(entry.key, entry.value);
  }
  text = text.replaceAllMapped(_wrappedWord, (match) {
    final joined = '${match[1]}${match[2]}';
    return _words.contains(normalizeIngredient(joined)) ? joined : match[0]!;
  });
  text = text.replaceAll('\u00ad', '');
  text = text.replaceAllMapped(_wordWithZero, (match) {
    final word = match[0]!;
    if (!word.contains('0')) return word;
    final repaired = word.replaceAll(
      _internalZero,
      word == word.toUpperCase() ? 'O' : 'o',
    );
    return _words.contains(normalizeIngredient(repaired)) ? repaired : word;
  });
  return text
      .split('\n')
      .map((line) => line.replaceAll(_horizontalSpace, ' ').trim())
      .join('\n')
      .trim();
}
