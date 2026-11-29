import '../models/allergy_models.dart';

class ParsedLabel {
  const ParsedLabel(this.evidence, {required this.isReadable});

  final List<IngredientEvidence> evidence;
  final bool isReadable;
}

class ParseIngredientText {
  // Keep these patterns in sync with backend/app/parser.py.
  static const _letters = 'a-ząćęłńóśźż';
  static final _sectionMarker = RegExp(
    r'(?<![a-ząćęłńóśźż0-9])(?:'
    r'((?:m[o0][żzži2]e\s+(?:(?:dodatkowo|r[oó]wnie[żz])\s+)?'
    r'[zżź]a[wv]iera[ćcč](?:[ \t]*:?\s+[śs]ladowe\s+ilo[śs]ci)?|'
    r'produkt\s+no[żzž]e\s+zawiera[ćcč]|'
    r'produkt\s+mo[żz]e\s+znierat|'
    r'(?:^[ \t]*|(?<=[.!?])[ \t]*|produkt\s+)m[o0][żzž]e\s+'
    r'(?:zawiea[ćcč]|(?:dodatkowo\s+)?zawierat)|'
    r'mog[ąa]\s+wyst[ęe]powa[ćc]|mo[żzž]liwa\s+obecno[śs][ćc]|[śs]ladowe\s+ilo[śs]ci|'
    r'(?:m[a4]y|rnay)\s+(?:also\s+)?con?ta[i1l]n'
    r'(?:\s+trace(?:s|\s+amounts?)\s+of)?|'
    r'may\s+be\s+present(?=\s*:)|(?:contains?\s+)?trace(?:s|\s+amounts?)\s+of|'
    r'(?:produced|manufactured|packed|processed|made)\s+(?:in(?:\s*a)?\s+(?:facility|f[ao]ctory)|'
    r'on\s+(?:shared\s+)?equipment)|^[ \t]*that\s+(?:processes|handles))'
    r'(?![a-ząćęłńóśźż0-9])|'
    r'tracesof(?=nuts\b)|'
    r'm[o0][żzž]e\s+zaw[il1]er[ai](?=mlek|orzech|sezam|jaj)|'
    r'm[o0][żzži2]e\s+[zżź]a[wv]ierać(?=[a-ząćęłńóśźż]))|'
    r'((?:[it]?ngredients|ingredient\s+list|'
    r'(?:[sśş](?:k[łltkz]?|[i1l][klt]?)|k[łl])ad[nm][i1l]k[i1l]?|sk[łl]ad)'
    r'[ \t]*[:\-–]|^[ \t]*(?:[it]?ngredients|ingredient\s+list|sk[łl]adniki|sk[łl]ad)'
    r'[ \t]*[.]?[ \t]*(?=\r?\n|$)|'
    r'^[ \t]*ingredients[ \t]+(?!(?:you|in|listed|are|for)\b)(?=[a-z])|'
    r'^[ \t]*\((?:pl|en)\)[ \t]+|^[ \t]*---[ \t]*(?=\r?$))|'
    r'((?:^[ \t]*|(?<=\.)[ \t]*)(?:contains|zawiera)[ \t]*:|'
    r'^[ \t]*contains[ \t]+(?=\S)(?!(?:less\s+than|more\s+than|at\s+least|up\s+to|traces)\b)|'
    r'allerg(?:y|en)\s+(?:advice|information)\s*[:.!]?\s*contains\b[ \t]*:?)|'
    r'((?:nutrition(?:al)?\s+(?:facts|information|values?|declaration|table|'
    r'advice|typical\s+values|(?:per|in)\s+100\s*g)|'
    r'nutrition(?:als?)?[ \t]*(?=[:\r\n]|$)|'
    r'warto[śs][ćc]\s+od[żz]ywcza|warto[śs]ci\s+od[żz]ywcze|'
    r'informacja\s+o\s+warto[śs]ci\s+od[żz]ywczej)(?![a-ząćęłńóśźż0-9])|'
    r'^[ \t]*(?:energy|energia|warto[śs][ćc]\s+energetyczna)[ \t:]+'
    r'(?=\d+(?:[.,]\d+)?[ \t]*(?:kj|kcal)\b)|'
    r'^[ \t]*(?:(?:per|na|w)[ \t]+100[ \t]*g[ \t]*(?=[:\r\n]|$)|'
    r'100[ \t]*g[ \t]*(?=:|\r?\n[ \t]*(?:energy|energia|kj|kcal|\d))))|'
    r'((?:ingr[ée]dients|ingredientes|ingredienti|zutaten|sudedamosios\s+dalys)[ \t]*:|'
    r'(?:^[ \t]*|(?<=[.!?/])[ \t]*)\((?:de|fr|tr|lt|it|es)\)(?=\s|$)|'
    r'(?:best\s+before|distributed\s+by|naj?lepiej\s+spo[żz]y[ćc]\s+przed|'
    r'przechowywanie|storage|preparation|spos[oó]b\s+(?:przygotowania|przechowywania)|'
    r'cooking\s+instructions)[ \t]*:|'
    r'opa[kl]owanie\s+zawiera\s+(?:oko[łl]o\s+)?\d+\s+porcj[eęi]\b|'
    r'^[ \t]*(?:additional\s+information|propozycja[ \t]*podania|serving\s+suggestion|'
    r'warunki\s+przechowywania)'
    r'[ \t]*[.:!]?[ \t]*(?=\r?\n|$)))',
    caseSensitive: false,
    multiLine: true,
  );
  static final _traceEnd = RegExp(
    r'(?<=\.)\s+(?:odpowiedni[aeoy]\s+dla|suitable\s+for|'
    r'excessive\s+consumption|store\s+(?:at|in))\b|'
    r'^[ \t]*(?:gb|uk|pl|en)[ \t]+(?=[a-ząćęłńóśźż]{2})',
    caseSensitive: false,
    multiLine: true,
  );
  static final _ocrWord = RegExp(
    '(?<![${_letters}0-9_])[$_letters]+(?:[013458|][$_letters]+)+'
    '(?![${_letters}0-9_])',
    caseSensitive: false,
  );
  static final _ocrArtifact = RegExp(r'[13458|]');
  static final _unreadable = RegExp(
    r'[�□■…]|\.{3}|[#?]{2}|\[\s*\?\s*\]|(?<!\S)\?(?!\S)|'
    '(?<=[$_letters])[#?]|[$_letters][01]/[01][$_letters]|'
    r'\blecytyn[ay]?\s+(?:\(\s*)?z\s+s[01o]\b',
    caseSensitive: false,
  );
  static final _unreadableTrace = RegExp(
    r'\bsrem(?=[ \t]*[.,;]|[\r\n]|$)',
    caseSensitive: false,
  );
  static final _readableWord = RegExp('[$_letters]{2}', caseSensitive: false);
  static final _whitespace = RegExp(r'\s+');
  static final _leadingPunctuation = RegExp(r'^[ :\-–]+');
  static final _leadingDots = RegExp(r'^\.+');
  static final _trailingPunctuation = RegExp(r'[ .:\-–]+$');
  static final _digit = RegExp(r'[0-9]');

  static bool containsSectionMarker(String text) =>
      _sectionMarker.hasMatch(text);

  List<IngredientEvidence> call(String rawText) => parse(rawText).evidence;

  ParsedLabel parse(String rawText) {
    final evidence = <IngredientEvidence>[];
    EvidenceLocation? location = EvidenceLocation.mainIngredient;
    var isIngredientList = true;
    var start = 0;
    var hasMainText = false;
    var hasUnbalancedGroup = false;
    var hasEmptyTraceList = false;

    void addSpan(int end) {
      final currentLocation = location;
      if (currentLocation == null) return;
      var span = rawText.substring(start, end);
      if (currentLocation == EvidenceLocation.traceStatement) {
        final boundary = _traceEnd.firstMatch(span);
        if (boundary != null) span = span.substring(0, boundary.start);
      }
      hasUnbalancedGroup = hasUnbalancedGroup || !_hasBalancedGroups(span);
      var hasReadableWord = false;
      for (final item in _split(span, currentLocation)) {
        evidence.add(item);
        hasReadableWord = hasReadableWord || _readableWord.hasMatch(item.text);
      }
      if (isIngredientList) {
        hasMainText = hasMainText || hasReadableWord;
      } else if (currentLocation == EvidenceLocation.traceStatement) {
        hasEmptyTraceList = hasEmptyTraceList || !hasReadableWord;
      }
    }

    for (final marker in _sectionMarker.allMatches(rawText)) {
      addSpan(marker.start);
      isIngredientList = marker.group(2) != null;
      location = marker.group(4) != null || marker.group(5) != null
          ? null
          : marker.group(1) != null
          ? EvidenceLocation.traceStatement
          : EvidenceLocation.mainIngredient;
      start = marker.end;
    }
    addSpan(rawText.length);
    final hasDamage =
        hasUnbalancedGroup ||
        hasEmptyTraceList ||
        evidence.any(
          (item) =>
              _unreadable.hasMatch(item.text) ||
              (item.location == EvidenceLocation.traceStatement &&
                  _unreadableTrace.hasMatch(item.text)) ||
              _ocrWord
                  .allMatches(item.text)
                  .any((match) => _ocrArtifact.hasMatch(match[0]!)),
        );
    return ParsedLabel(evidence, isReadable: hasMainText && !hasDamage);
  }

  bool _hasBalancedGroups(String text) {
    final expected = <String>[];
    for (var index = 0; index < text.length; index++) {
      final char = text[index];
      if (char == '(' || char == '[') {
        expected.add(char == '(' ? ')' : ']');
      } else if ((char == ')' || char == ']') &&
          (expected.isEmpty || expected.removeLast() != char)) {
        return false;
      }
    }
    return expected.isEmpty;
  }

  Iterable<IngredientEvidence> _split(
    String text,
    EvidenceLocation location,
  ) sync* {
    final spans = <String>[];
    var depth = 0;
    var start = 0;
    for (var index = 0; index < text.length; index++) {
      final char = text[index];
      if (char == '(' || char == '[') {
        depth++;
      } else if (char == ')' || char == ']') {
        if (depth > 0) depth--;
      } else if (depth == 0 && ',;•'.contains(char)) {
        if (char == ',' &&
            index > 0 &&
            index + 1 < text.length &&
            _digit.hasMatch(text[index - 1]) &&
            _digit.hasMatch(text[index + 1])) {
          continue;
        }
        spans.add(text.substring(start, index));
        start = index + 1;
      }
    }
    spans.add(text.substring(start));

    for (final span in spans) {
      var original = span
          .trim()
          .replaceFirst(_leadingPunctuation, '')
          .trimLeft();
      if (!original.startsWith('...')) {
        original = original.replaceFirst(_leadingDots, '').trimLeft();
      }
      if (!original.endsWith('...')) {
        original = original.replaceFirst(_trailingPunctuation, '').trimRight();
      }
      final value = original.replaceAll(_whitespace, ' ');
      if (value.length >= 2 || _unreadable.hasMatch(value)) {
        yield IngredientEvidence(
          text: value,
          location: location,
          sourceSpan: original,
        );
      }
    }
  }
}
