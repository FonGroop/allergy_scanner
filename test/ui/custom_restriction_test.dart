import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/use_cases/typo_matcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'localization_test.dart' show openApp;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('suggests vocabulary terms one typo away, never unrelated words', () {
    expect(TypoMatcher.suggestions('orzehy').map((t) => t.id), ['en:nuts']);
    expect(TypoMatcher.suggestions('glutem').map((t) => t.id), ['en:gluten']);
    expect(TypoMatcher.suggestions('powietrze'), isEmpty);
    expect(TypoMatcher.suggestions('milk'), isEmpty);
  });

  Future<void> typeIngredient(WidgetTester tester, String value) async {
    final field = find.widgetWithText(TextField, 'Add one ingredient');
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  testWidgets('an unrecognized word is added only after confirmation', (
    tester,
  ) async {
    final app = await openApp(tester, 'en');
    app.router.go('/profile/edit');
    await tester.pumpAndSettle();

    await typeIngredient(tester, 'powietrze');
    expect(find.text('Ingredient not recognized'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsNothing);

    await typeIngredient(tester, 'powietrze');
    await tester.tap(find.byKey(const ValueKey('add-exact-phrase')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'powietrze'), findsOneWidget);
    expect(find.byKey(const ValueKey('exact-phrase-legend')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('save-profile')));
    await tester.pumpAndSettle();
    final saved = app.profiles.profile!.restrictions.last;
    expect(saved.id, 'custom:powietrze');
    expect(saved.exactMatchOnly, isTrue);
  });

  testWidgets('a misspelled allergen offers the recognized one', (
    tester,
  ) async {
    final app = await openApp(tester, 'en');
    app.router.go('/profile/edit');
    await tester.pumpAndSettle();

    await typeIngredient(tester, 'orzehy');
    expect(find.text('Did you mean…'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Tree nuts'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsNothing);
    expect(find.byKey(const ValueKey('exact-phrase-legend')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('save-profile')));
    await tester.pumpAndSettle();
    expect(
      app.profiles.profile!.restrictions.map((r) => r.id),
      containsAll(['en:milk', 'en:nuts']),
    );
    expect(
      app.profiles.profile!.restrictions.any(
        (r) => r.kind == RestrictionKind.customAvoid,
      ),
      isFalse,
    );
  });
}
