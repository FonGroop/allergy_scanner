import 'dart:convert';
import 'dart:io';

import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/use_cases/parse_ingredient_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final cases =
      (jsonDecode(File('test/fixtures/label_sections.json').readAsStringSync())
              as List<dynamic>)
          .cast<Map<String, dynamic>>();

  for (final item in cases) {
    test(item['name'] as String, () {
      final result = ParseIngredientText().parse(item['text'] as String);
      expect(result.isReadable, item['readable']);
      expect(
        result.evidence
            .where((item) => item.location == EvidenceLocation.mainIngredient)
            .map((item) => item.sourceSpan),
        item['main'],
      );
      expect(
        result.evidence
            .where((item) => item.location == EvidenceLocation.traceStatement)
            .map((item) => item.sourceSpan),
        item['trace'],
      );
    });
  }

  test('offline scan refuses completeness for unreadable label text', () async {
    SharedPreferences.setMockInitialValues({});
    final result = await LocalScanRepository().analyzeIngredients(
      text: 'Ingredients: rice, m###o, salt.',
      source: ScanSource.labelOcr,
      profile: const SafetyProfile(
        subjectType: ProfileSubjectType.self,
        alias: 'Me',
      ),
      userConfirmedCompleteLabel: true,
      locale: 'en',
    );
    expect(result.status, ResultStatus.inconclusive);
    expect(result.quality.reasons, contains(DataQualityReason.lowOcrQuality));
  });
}
