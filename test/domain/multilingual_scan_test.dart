import 'dart:convert';
import 'dart:io';

import 'package:allergy_scanner/domain/catalog/ingredient_vocabulary.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/use_cases/evaluate_scan.dart';
import 'package:allergy_scanner/domain/use_cases/parse_ingredient_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final cases =
      jsonDecode(
            File('test/fixtures/multilingual_scans.json').readAsStringSync(),
          )
          as List<dynamic>;
  for (final item in cases.cast<Map<String, dynamic>>()) {
    test(item['name'] as String, () {
      final result = EvaluateScan()(
        profile: SafetyProfile(
          subjectType: ProfileSubjectType.self,
          alias: 'Me',
          restrictions: [
            for (final id
                in (item['restrictions'] as List<dynamic>).cast<String>())
              Restriction(
                id: id,
                displayName:
                    IngredientVocabulary.byId(id)?.en ??
                    id.replaceFirst('custom:', '').replaceAll('-', ' '),
                kind: id.startsWith('custom:')
                    ? RestrictionKind.customAvoid
                    : RestrictionKind.euAllergen,
                exactMatchOnly: id.startsWith('custom:'),
              ),
          ],
        ),
        source: ScanSource.labelOcr,
        evidence: ParseIngredientText()(item['text'] as String),
        quality: const DataQuality(isComplete: true),
      );
      expect(result.status.name, item['status']);
      if (item.containsKey('strength')) {
        expect(
          result.matches.every((m) => m.strength.name == item['strength']),
          isTrue,
        );
      }
      for (final location in EvidenceLocation.values) {
        expect(
          result.matches
              .where((m) => m.evidence.location == location)
              .map((m) => m.restriction.id)
              .toSet(),
          ((item['expected'] as Map<String, dynamic>)[location.name]
                      as List<dynamic>? ??
                  [])
              .toSet(),
        );
      }
    });
  }

  test('duplicate findings preserve both main and trace locations', () {
    final milk = IngredientVocabulary.byId('en:milk')!.restriction;
    final result = EvaluateScan()(
      profile: SafetyProfile(
        subjectType: ProfileSubjectType.self,
        alias: 'Me',
        restrictions: [milk, milk],
      ),
      source: ScanSource.manual,
      evidence: ParseIngredientText()('Milk, MILK. May contain milk, milk.'),
      quality: const DataQuality(isComplete: true),
    );
    expect(result.matches, hasLength(2));
    expect(result.status, ResultStatus.danger);
    expect(
      result.matches.map((m) => m.evidence.location).toSet(),
      EvidenceLocation.values.toSet(),
    );
  });

  test('Dart vocabulary stays identical to the backend source', () {
    final terms =
        jsonDecode(
              File(
                'backend/app/data/ingredient_vocabulary.json',
              ).readAsStringSync(),
            )
            as List<dynamic>;
    expect(
      IngredientVocabulary.typoProtectedWords,
      (jsonDecode(
                File(
                  'backend/app/data/typo_protected_words.json',
                ).readAsStringSync(),
              )
              as List<dynamic>)
          .toSet(),
    );
    expect(IngredientVocabulary.all.length, terms.length);
    for (final term in terms.cast<Map<String, dynamic>>()) {
      final dartTerm = IngredientVocabulary.byId(term['id'] as String)!;
      expect(dartTerm.en, term['en']);
      expect(dartTerm.pl, term['pl']);
      expect(dartTerm.kind.name, term['kind']);
      expect(dartTerm.aliases, term['aliases']);
    }
  });
}
