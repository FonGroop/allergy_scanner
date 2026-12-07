import 'package:uuid/uuid.dart';

import '../catalog/ingredient_vocabulary.dart';
import '../models/allergy_models.dart';
import 'typo_matcher.dart';

class EvaluateScan {
  EvaluateScan({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  ScanResult call({
    required SafetyProfile profile,
    required ScanSource source,
    required List<IngredientEvidence> evidence,
    required DataQuality quality,
    ProductInfo product = const ProductInfo(source: 'Local analysis'),
    DateTime? now,
  }) {
    evidence = {
      for (final item in evidence)
        (item.location, item.canonicalId, normalizeIngredient(item.text)): item,
    }.values.toList();
    final matches = <RestrictionMatch>[];
    final seen = <(String, EvidenceLocation, String?, String)>{};
    for (final item in evidence) {
      for (final restriction in profile.restrictions) {
        final strength = _match(restriction, item);
        if (strength != null &&
            seen.add((
              IngredientVocabulary.forRestriction(restriction)?.id ??
                  restriction.id,
              item.location,
              item.canonicalId,
              normalizeIngredient(item.text),
            ))) {
          matches.add(
            RestrictionMatch(
              restriction: restriction,
              evidence: item,
              strength: strength,
            ),
          );
        }
      }
    }

    final hasDirect = matches.any(
      (match) =>
          match.evidence.location == EvidenceLocation.mainIngredient &&
          match.strength != MatchStrength.ambiguous,
    );
    final hasTraceOrAmbiguous = matches.any(
      (match) =>
          match.evidence.location == EvidenceLocation.traceStatement ||
          match.strength == MatchStrength.ambiguous,
    );

    final status = hasDirect
        ? ResultStatus.danger
        : hasTraceOrAmbiguous
        ? ResultStatus.caution
        : quality.isComplete
        ? ResultStatus.noConflictDetected
        : ResultStatus.inconclusive;
    final timestamp = now ?? DateTime.now().toUtc();

    return ScanResult(
      id: _uuid.v4(),
      ruleSetVersion: 'eu14-pl-en-label-9',
      source: source,
      status: status,
      product: product,
      evidence: evidence,
      matches: matches,
      quality: quality,
      createdAt: timestamp,
      expiresAt: timestamp.add(const Duration(days: 365)),
      origin: ScanOrigin.device,
    );
  }

  /// Suggestions can add possible matches while retaining the first evaluation.
  ScanResult addPossibleMatches({
    required ScanResult result,
    required SafetyProfile profile,
    required List<IngredientCorrection> corrections,
  }) {
    if (result.source != ScanSource.labelOcr) return result;
    final matches = [...result.matches];
    final found = {
      for (final match in matches)
        (match.restriction.id, match.evidence.location),
    };
    for (final correction in corrections) {
      final original = correction.original;
      final suggested = correction.suggested;
      if (!result.evidence.contains(original) ||
          suggested.canonicalId != null ||
          original.location != suggested.location ||
          suggested.sourceSpan != (original.sourceSpan ?? original.text)) {
        continue;
      }
      for (final restriction in profile.restrictions) {
        if (IngredientVocabulary.forRestriction(restriction) == null) continue;
        final key = (restriction.id, original.location);
        if (found.contains(key)) continue;
        final strength = _match(restriction, suggested);
        if (strength != MatchStrength.exactText &&
            strength != MatchStrength.synonym) {
          continue;
        }
        found.add(key);
        matches.add(
          RestrictionMatch(
            restriction: restriction,
            evidence: suggested,
            strength: MatchStrength.ambiguous,
          ),
        );
      }
    }
    if (matches.length == result.matches.length) return result;
    return result.copyWith(
      matches: matches,
      status: result.status == ResultStatus.danger
          ? ResultStatus.danger
          : ResultStatus.caution,
    );
  }

  MatchStrength? _match(Restriction restriction, IngredientEvidence evidence) {
    final canonicalId = evidence.canonicalId;
    if (canonicalId != null && canonicalId == restriction.id) {
      return MatchStrength.canonical;
    }

    final term = IngredientVocabulary.forRestriction(restriction);
    if (term != null && canonicalId == term.id) return MatchStrength.canonical;
    final restrictionId = term?.id ?? restriction.id;
    var haystack = normalizeIngredient(evidence.text);
    final isTrace = evidence.location == EvidenceLocation.traceStatement;
    final aliases = [
      ...restriction.aliases,
      ...?term?.aliases,
      if (isTrace && restrictionId == 'en:milk') 'dairy',
    ];
    final names = {restriction.displayName, ...aliases}.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final alias in names) {
      final escaped = RegExp.escape(normalizeIngredient(alias));
      haystack = haystack.replaceAll(
        RegExp(
          '(?:^|\\s)(?:$escaped free|(?:free from|without|no|bez|nie zawiera) $escaped)(?=\\s|\$)',
        ),
        ' ',
      );
    }
    if (restrictionId == 'en:gluten') {
      for (final phrase in const [
        'wheat maltodextrin',
        'maltodekstryna pszenna',
        'wheat glucose syrup',
        'syrop glukozowy z pszenicy',
        'barley glucose syrup',
        'syrop glukozowy z jęczmienia',
        'gluten faee',
      ]) {
        haystack = _removePhrase(haystack, phrase);
      }
    }
    if (restrictionId == 'en:milk') {
      for (final phrase in const [
        'cocoa butter',
        'cacao butter',
        'coconut milk',
        'coconut cream',
        'peanut butter',
        'masło kakaowe',
        'masła kakaowego',
        'mleko kokosowe',
        'mleka kokosowego',
        'masło orzechowe',
        'non dairy',
      ]) {
        haystack = _removePhrase(haystack, phrase);
      }
    }
    if (restrictionId == 'en:nuts') {
      final peanuts = [...IngredientVocabulary.byId('en:peanuts')!.aliases]
        ..sort((a, b) => b.length.compareTo(a.length));
      for (final phrase in peanuts) {
        haystack = _removePhrase(haystack, phrase);
      }
    }
    haystack = normalizeIngredient(haystack);
    if (_containsPhrase(
      haystack,
      normalizeIngredient(restriction.displayName),
    )) {
      return MatchStrength.exactText;
    }
    for (final alias in aliases) {
      if (_containsPhrase(haystack, normalizeIngredient(alias))) {
        return restriction.exactMatchOnly
            ? MatchStrength.exactText
            : MatchStrength.synonym;
      }
    }
    if (term != null &&
        canonicalId == null &&
        TypoMatcher.matches(haystack, term.aliases, trace: isTrace)) {
      return MatchStrength.ambiguous;
    }
    return null;
  }

  String _removePhrase(String text, String phrase) => text.replaceAll(
    RegExp('(?:^|\\s)${RegExp.escape(normalizeIngredient(phrase))}(?=\\s|\$)'),
    ' ',
  );

  bool _containsPhrase(String haystack, String needle) {
    if (needle.isEmpty) return false;
    return RegExp(
      '(?:^|\\s)${RegExp.escape(needle)}(?:\\s|\$)',
    ).hasMatch(haystack);
  }
}
