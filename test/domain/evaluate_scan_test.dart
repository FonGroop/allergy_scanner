import 'package:allergy_scanner/domain/catalog/eu_allergen_catalog.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/use_cases/evaluate_scan.dart';
import 'package:allergy_scanner/domain/use_cases/parse_ingredient_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final evaluator = EvaluateScan();
  final milk = EuAllergenCatalog.byId('en:milk')!;
  final gluten = EuAllergenCatalog.byId('en:gluten')!;

  SafetyProfile profile(Restriction restriction) => SafetyProfile(
    subjectType: ProfileSubjectType.self,
    alias: 'Me',
    restrictions: [restriction],
  );

  test('direct synonym match is danger', () {
    final result = evaluator(
      profile: profile(milk),
      source: ScanSource.manual,
      evidence: const [
        IngredientEvidence(
          text: 'kazeina',
          location: EvidenceLocation.mainIngredient,
        ),
      ],
      quality: const DataQuality(isComplete: true),
    );

    expect(result.status, ResultStatus.danger);
    expect(result.matches.single.strength, MatchStrength.synonym);
  });

  test('trace match is caution', () {
    final result = evaluator(
      profile: profile(milk),
      source: ScanSource.labelOcr,
      evidence: const [
        IngredientEvidence(
          text: 'milk',
          location: EvidenceLocation.traceStatement,
        ),
      ],
      quality: const DataQuality(isComplete: true),
    );

    expect(result.status, ResultStatus.caution);
  });

  test('incomplete no-match evidence can never be green', () {
    final result = evaluator(
      profile: profile(milk),
      source: ScanSource.labelOcr,
      evidence: const [
        IngredientEvidence(
          text: 'water',
          location: EvidenceLocation.mainIngredient,
        ),
      ],
      quality: const DataQuality(
        isComplete: false,
        reasons: [DataQualityReason.userDidNotConfirmCompleteness],
      ),
    );

    expect(result.status, ResultStatus.inconclusive);
  });

  test('regulated wheat maltodextrin exemption does not trigger gluten', () {
    final result = evaluator(
      profile: profile(gluten),
      source: ScanSource.manual,
      evidence: const [
        IngredientEvidence(
          text: 'maltodekstryna pszenna',
          location: EvidenceLocation.mainIngredient,
        ),
      ],
      quality: const DataQuality(isComplete: true),
    );

    expect(result.status, ResultStatus.noConflictDetected);
    expect(result.matches, isEmpty);
  });

  test('parser separates may-contain evidence', () {
    final evidence = ParseIngredientText()(
      'Składniki: mąka, cukier. Może zawierać mleko, orzechy.',
    );

    expect(
      evidence
          .where((item) => item.location == EvidenceLocation.mainIngredient)
          .map((item) => item.text),
      ['mąka', 'cukier'],
    );
    expect(
      evidence
          .where((item) => item.location == EvidenceLocation.traceStatement)
          .map((item) => item.text),
      ['mleko', 'orzechy'],
    );
  });
}
