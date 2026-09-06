import 'package:uuid/uuid.dart';

import '../models/allergy_models.dart';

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
    final matches = <RestrictionMatch>[];
    for (final item in evidence) {
      for (final restriction in profile.restrictions) {
        final strength = _match(restriction, item);
        if (strength != null) {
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
      source: source,
      status: status,
      product: product,
      evidence: evidence,
      matches: matches,
      quality: quality,
      createdAt: timestamp,
      expiresAt: timestamp.add(const Duration(days: 365)),
    );
  }

  MatchStrength? _match(Restriction restriction, IngredientEvidence evidence) {
    final canonicalId = evidence.canonicalId;
    if (canonicalId != null && canonicalId == restriction.id) {
      return MatchStrength.canonical;
    }

    final haystack = _normalize(evidence.text);
    final displayName = _normalize(restriction.displayName);
    if (_containsPhrase(haystack, displayName)) {
      return MatchStrength.exactText;
    }

    for (final alias in restriction.aliases) {
      if (_isRegulatoryExemption(restriction.id, haystack, alias)) continue;
      if (_containsPhrase(haystack, _normalize(alias))) {
        return restriction.exactMatchOnly
            ? MatchStrength.exactText
            : MatchStrength.synonym;
      }
    }
    return null;
  }

  bool _isRegulatoryExemption(String restrictionId, String text, String alias) {
    if (restrictionId != 'en:gluten') return false;
    const exemptions = [
      'wheat maltodextrin',
      'maltodekstryna pszenna',
      'wheat glucose syrup',
      'syrop glukozowy z pszenicy',
      'barley glucose syrup',
      'syrop glukozowy z jęczmienia',
    ];
    return exemptions.any(text.contains) && text.contains(_normalize(alias));
  }

  bool _containsPhrase(String haystack, String needle) {
    if (needle.isEmpty) return false;
    return RegExp(
      '(?:^|\\s)${RegExp.escape(needle)}(?:\\s|\$)',
    ).hasMatch(haystack);
  }

  String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9ąćęłńóśźż]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
