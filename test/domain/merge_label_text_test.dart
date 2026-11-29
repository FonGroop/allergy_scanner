import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/domain/catalog/ingredient_vocabulary.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/use_cases/merge_label_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('removes an overlap even if OCR wraps it differently', () {
    const first = 'Ingredients: rice flour, sunflower oil,\ncane sugar,';
    expect(
      mergeLabelText(first, 'SUNFLOWER OIL, cane sugar, salt.'),
      '$first salt.',
    );
  });

  test('keeps reviewed text when the new photo belongs at the start', () {
    expect(
      mergeLabelText(
        'oat flour, MILK POWDER, salt.',
        'Ingredients: sugar, oat flour, milk powder,',
      ),
      'Ingredients: sugar, oat flour, MILK POWDER, salt.',
    );
  });

  test('ignores an exact photo and a clearly duplicated smaller crop', () {
    const whole = 'Składniki: cukier, mąka żytnia, mleko w proszku, sól.';
    expect(mergeLabelText(whole, whole.toUpperCase()), whole);
    expect(mergeLabelText(whole, 'Mąka żytnia, mleko w proszku'), whole);
  });

  test('joins each overlapping row of a curved Polish label', () {
    const left =
        'Składniki: cukier, mąka pszenna,\nMoże zawierać orzeszki ziemne';
    const right = 'mąka pszenna, mleko w proszku.\norzeszki ziemne i sezam.';
    const label =
        'Składniki: cukier, mąka pszenna, mleko w proszku.\n'
        'Może zawierać orzeszki ziemne i sezam.';
    expect(mergeLabelText(left, right), label);
    expect(mergeLabelText(right, left), label);
  });

  test('joins offset rows with words clipped at the photo edges', () {
    const left =
        'Oat and rice cookies\n'
        'Ingredients: wheat flour, whole milk powder, su\n'
        'May contain roasted peanuts and toasted se';
    const right =
        'eat flour, whole milk powder, sugar.\n'
        'asted peanuts and toasted sesame.\n'
        'Storage: Keep dry.';
    const label =
        'Oat and rice cookies\n'
        'Ingredients: wheat flour, whole milk powder, sugar.\n'
        'May contain roasted peanuts and toasted sesame.\n'
        'Storage: Keep dry.';
    expect(mergeLabelText(left, right), label);
    expect(mergeLabelText(right, left), label);
  });

  test('a third photo can join two previously disconnected parts', () {
    const start = 'Ingredients: wheat flour, rolled oats,';
    const end = 'whole milk powder, salt. May contain peanuts.';
    final separated = mergeLabelText(start, end);
    expect(separated, '$start$labelFragmentSeparator$end');
    expect(
      mergeLabelText(
        separated,
        'rolled oats, sunflower oil, whole milk powder,',
      ),
      '$start sunflower oil, $end',
    );
  });

  test('deduplicates repeated lines around different OCR readings', () {
    const first =
        'Ingredients: wheat flour, cane sugar,\n'
        'sunflower oil, natural vanilla aroma,\n'
        'whole mi1k powder,\n'
        'rolled oats, sea salt.\n'
        'May contain peanuts.';
    const second =
        'Chocolate cookies\n'
        'Ingredients: wheat flour, cane sugar,\n'
        'SUNFLOWER OIL, natural vanilla aroma,\n'
        'whole milk powder,\n'
        'rolled oats, sea salt.\n'
        'May contain peanuts.\n'
        'Storage: Keep dry.';
    const merged =
        'Chocolate cookies\n'
        'Ingredients: wheat flour, cane sugar,\n'
        'sunflower oil, natural vanilla aroma,\n'
        'whole mi1k powder,\n'
        'whole milk powder,\n'
        'rolled oats, sea salt.\n'
        'May contain peanuts.\n'
        'Storage: Keep dry.';
    expect(mergeLabelText(first, second), merged);
  });

  test(
    'keeps parts separate when the overlapping readings disagree on scope',
    () {
      const first =
          'Ingredients: oats,\nfinely ground almond flour,\nfine sea salt.';
      const second =
          'May contain peanuts,\nfinely ground almond flour,\nfine sea salt.';
      expect(
        mergeLabelText(first, second),
        '$first$labelFragmentSeparator$second',
      );
    },
  );

  test('keeps conflicting qualifiers and spellings for review', () {
    for (final first in [
      'Ingredients: coconut milk powder',
      'Ingredients: mi1k powder,',
    ]) {
      const second = 'milk powder, sugar.';
      expect(
        mergeLabelText(first, second),
        '$first$labelFragmentSeparator$second',
      );
    }
  });

  test(
    'offline analysis preserves direct and trace evidence across photos',
    () async {
      SharedPreferences.setMockInitialValues({});
      final text = mergeLabelText(
        'Składniki: ryż. Może zawierać orzeszki ziemne.',
        'Mleko w proszku, sól.',
      );
      final result = await LocalScanRepository().analyzeIngredients(
        text: text,
        source: ScanSource.labelOcr,
        profile: SafetyProfile(
          alias: 'Me',
          subjectType: ProfileSubjectType.self,
          restrictions: [
            IngredientVocabulary.byId('en:milk')!.restriction,
            IngredientVocabulary.byId('en:peanuts')!.restriction,
          ],
        ),
        userConfirmedCompleteLabel: true,
        locale: 'pl',
      );
      expect(result.status, ResultStatus.danger);
      expect(
        {
          for (final match in result.matches)
            match.restriction.id: match.evidence.location,
        },
        {
          'en:milk': EvidenceLocation.mainIngredient,
          'en:peanuts': EvidenceLocation.traceStatement,
        },
      );
    },
  );
}
