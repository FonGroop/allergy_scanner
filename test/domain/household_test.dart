import 'dart:convert';

import 'package:allergy_scanner/domain/catalog/eu_allergen_catalog.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/use_cases/evaluate_scan.dart';
import 'package:allergy_scanner/domain/use_cases/household.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final milk = EuAllergenCatalog.byId('en:milk')!;
  final peanuts = EuAllergenCatalog.byId('en:peanuts')!;
  final gluten = EuAllergenCatalog.byId('en:gluten')!;

  final me = SafetyProfile(
    subjectType: ProfileSubjectType.self,
    alias: 'Viktor',
    restrictions: [milk],
  );
  final child = SafetyProfile(
    id: 'm-child',
    subjectType: ProfileSubjectType.child,
    alias: 'Zosia',
    restrictions: [peanuts, milk],
  );
  final partner = SafetyProfile(
    id: 'm-partner',
    subjectType: ProfileSubjectType.partner,
    alias: 'Ola',
    restrictions: [gluten],
  );

  const evidence = [
    IngredientEvidence(
      text: 'orzeszki ziemne',
      location: EvidenceLocation.mainIngredient,
    ),
    IngredientEvidence(
      text: 'mleko',
      location: EvidenceLocation.traceStatement,
    ),
  ];
  const complete = DataQuality(isComplete: true);

  // A result from a server that only knows the account owner.
  ScanResult ownerOnly() => EvaluateScan()(
    profile: me,
    source: ScanSource.barcode,
    evidence: evidence,
    quality: complete,
  );

  test('a single person is scanned with their own profile', () {
    expect(Household.combine([me]), same(me));
    final combined = Household.combine([me, child, partner]);
    expect(combined.id, 'household');
    expect(
      combined.restrictions.map((item) => item.id),
      unorderedEquals(['en:milk', 'en:peanuts', 'en:gluten']),
    );
  });

  test('everyone selected is checked and the worst verdict wins', () {
    final result = Household.apply(ownerOnly(), [me, child, partner]);
    expect(result.status, ResultStatus.danger);
    expect(result.checkedFor.map((person) => person.id), [
      'primary',
      'm-child',
      'm-partner',
    ]);
    final verdicts = {
      for (final verdict in Household.verdicts(result))
        verdict.person.alias: verdict.status,
    };
    expect(verdicts, {
      'Zosia': ResultStatus.danger,
      'Viktor': ResultStatus.caution,
      'Ola': ResultStatus.noConflictDetected,
    });
    expect(Household.verdicts(result).first.person.alias, 'Zosia');
    expect(Household.ownersOf(result, peanuts).map((person) => person.alias), [
      'Zosia',
    ]);
    expect(Household.ownersOf(result, milk).map((person) => person.alias), [
      'Viktor',
      'Zosia',
    ]);
  });

  test('people who were not selected never change the verdict', () {
    final result = Household.apply(ownerOnly(), [partner]);
    expect(result.status, ResultStatus.noConflictDetected);
    expect(result.matches, isEmpty);
    expect(result.checkedFor.single.alias, 'Ola');
  });

  test('an incomplete label stays inconclusive for people without matches', () {
    final result = Household.apply(
      ownerOnly().copyWith(
        quality: const DataQuality(isComplete: false),
        status: ResultStatus.caution,
      ),
      [me, partner],
    );
    final verdicts = {
      for (final verdict in Household.verdicts(result))
        verdict.person.alias: verdict.status,
    };
    expect(verdicts['Ola'], ResultStatus.inconclusive);
    expect(verdicts['Viktor'], ResultStatus.caution);
  });

  test('household results survive a JSON round trip', () {
    final result = Household.apply(ownerOnly(), [me, child]);
    final restored = ScanResult.fromJson(
      jsonDecode(jsonEncode(result.toJson())) as Map<String, Object?>,
    );
    expect(restored.checkedFor, result.checkedFor);
    expect(Household.verdicts(restored).first.status, ResultStatus.danger);
  });
}
