import '../catalog/ingredient_vocabulary.dart';
import '../models/allergy_models.dart';
import 'evaluate_scan.dart';

/// The account owner's profile. It always exists and cannot be removed.
const primaryProfileId = 'primary';

/// The account owner plus up to seven household members (the server enforces
/// the same limit).
const maxHouseholdSize = 8;

/// One person's outcome for a product checked for several people.
class PersonVerdict {
  const PersonVerdict(this.person, this.status, this.matches);

  final CheckedPerson person;
  final ResultStatus status;
  final List<RestrictionMatch> matches;
}

/// Checks one product for several people at once.
///
/// A household scan is evaluated once against the union of everyone's
/// restrictions. Every match keeps its restriction, and each [CheckedPerson]
/// records which restrictions belonged to them at scan time, so each person's
/// verdict follows from the shared matches without a second analysis.
abstract final class Household {
  /// The restriction set to scan with. A single person is used as is.
  static SafetyProfile combine(List<SafetyProfile> people) {
    if (people.isEmpty) throw ArgumentError('At least one person is required');
    if (people.length == 1) return people.single;
    final restrictions = <String, Restriction>{
      for (final person in people)
        for (final restriction in person.restrictions)
          restriction.id: restriction,
    };
    return SafetyProfile(
      id: 'household',
      subjectType: people.first.subjectType,
      alias: people.map((person) => person.alias).join(', '),
      restrictions: restrictions.values.toList(growable: false),
      version: people.fold(0, (sum, person) => sum + person.version),
    );
  }

  static List<CheckedPerson> snapshot(List<SafetyProfile> people) => [
    for (final person in people)
      CheckedPerson(
        id: person.id,
        alias: person.alias,
        subjectType: person.subjectType,
        restrictionIds: [
          for (final restriction in person.restrictions) restriction.id,
        ],
      ),
  ];

  /// Adds the household view to a result: re-checks its evidence against
  /// everyone selected, keeps only matches that concern them, and records who
  /// the product was checked for.
  ///
  /// A server that does not know the household evaluates the account owner
  /// only; its matches are kept when the owner was selected and dropped
  /// otherwise, so nobody unselected changes the verdict.
  static ScanResult apply(
    ScanResult result,
    List<SafetyProfile> people, {
    EvaluateScan? evaluator,
  }) {
    final checked = snapshot(people);
    final local = (evaluator ?? EvaluateScan())(
      profile: combine(people),
      source: result.source,
      evidence: result.evidence,
      quality: result.quality,
      product: result.product,
    );
    final keys = {for (final person in checked) ..._personKeys(person)};
    final merged =
        <(String, EvidenceLocation, String?, String), RestrictionMatch>{};
    for (final match in [...result.matches, ...local.matches]) {
      if (!_matchKeys(match).any(keys.contains)) continue;
      merged.putIfAbsent(_dedupeKey(match), () => match);
    }
    final matches = merged.values.toList(growable: false);
    final selectedIds = {for (final person in checked) person.id};
    final serverCheckedSame =
        result.checkedFor.isNotEmpty &&
        {
          for (final person in result.checkedFor) person.id,
        }.containsAll(selectedIds);
    final serverRelevant =
        serverCheckedSame ||
        (result.checkedFor.isEmpty && selectedIds.contains(primaryProfileId));
    var status = statusFor(matches, result.quality);
    if (serverRelevant) status = worst(status, result.status);
    return result.copyWith(
      matches: matches,
      status: status,
      checkedFor: checked,
    );
  }

  /// Each checked person's verdict, most at risk first.
  static List<PersonVerdict> verdicts(ScanResult result) {
    final verdicts = [
      for (final person in result.checkedFor)
        () {
          final keys = _personKeys(person);
          final matches = [
            for (final match in result.matches)
              if (_matchKeys(match).any(keys.contains)) match,
          ];
          return PersonVerdict(
            person,
            statusFor(matches, result.quality),
            matches,
          );
        }(),
    ];
    final order = [for (final (index, _) in verdicts.indexed) index]
      ..sort((a, b) {
        final byRisk = _risk(
          verdicts[b].status,
        ).compareTo(_risk(verdicts[a].status));
        return byRisk != 0 ? byRisk : a.compareTo(b);
      });
    return [for (final index in order) verdicts[index]];
  }

  /// Who a restriction in a household result belongs to.
  static List<CheckedPerson> ownersOf(
    ScanResult result,
    Restriction restriction,
  ) {
    final keys = _restrictionKeys(restriction);
    return [
      for (final person in result.checkedFor)
        if (_personKeys(person).any(keys.contains)) person,
    ];
  }

  /// The same rules as the evaluator: a definite main ingredient is a
  /// conflict, a trace or uncertain reading needs checking, and no match only
  /// counts as safe when the label was complete.
  static ResultStatus statusFor(
    List<RestrictionMatch> matches,
    DataQuality quality,
  ) {
    final direct = matches.any(
      (match) =>
          match.evidence.location == EvidenceLocation.mainIngredient &&
          match.strength != MatchStrength.ambiguous,
    );
    if (direct) return ResultStatus.danger;
    if (matches.isNotEmpty) return ResultStatus.caution;
    return quality.isComplete
        ? ResultStatus.noConflictDetected
        : ResultStatus.inconclusive;
  }

  static ResultStatus worst(ResultStatus a, ResultStatus b) =>
      _risk(a) >= _risk(b) ? a : b;

  static int _risk(ResultStatus status) => switch (status) {
    ResultStatus.danger => 3,
    ResultStatus.caution => 2,
    ResultStatus.inconclusive => 1,
    ResultStatus.noConflictDetected => 0,
  };

  static Set<String> _personKeys(CheckedPerson person) => {
    for (final id in person.restrictionIds) ...{
      id,
      ?IngredientVocabulary.byId(id)?.id,
    },
  };

  static Set<String> _restrictionKeys(Restriction restriction) => {
    restriction.id,
    ?IngredientVocabulary.forRestriction(restriction)?.id,
  };

  static Set<String> _matchKeys(RestrictionMatch match) =>
      _restrictionKeys(match.restriction);

  static (String, EvidenceLocation, String?, String) _dedupeKey(
    RestrictionMatch match,
  ) => (
    IngredientVocabulary.forRestriction(match.restriction)?.id ??
        match.restriction.id,
    match.evidence.location,
    match.evidence.canonicalId,
    normalizeIngredient(match.evidence.text),
  );
}
