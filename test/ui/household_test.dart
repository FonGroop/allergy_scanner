import 'dart:async';

import 'package:allergy_scanner/domain/catalog/ingredient_vocabulary.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/ui/features/result/result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'localization_test.dart' show openApp;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  SafetyProfile zosia() => SafetyProfile(
    id: 'm-zosia',
    subjectType: ProfileSubjectType.child,
    alias: 'Zosia',
    restrictions: [IngredientVocabulary.byId('en:peanuts')!.restriction],
  );

  testWidgets('a family member can be added from the profile tab', (
    tester,
  ) async {
    final app = await openApp(tester, 'en');
    expect(find.text('Add a family member'), findsOneWidget);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-person')));
    await tester.pumpAndSettle();
    expect(find.text('New person'), findsOneWidget);
    expect(find.text('Who is this?'), findsOneWidget);
    await tester.tap(find.text('Partner'));
    await tester.enterText(find.byKey(const ValueKey('profile-alias')), 'Ola');
    final gluten = find.byKey(const ValueKey('allergen-en:gluten'));
    await tester.ensureVisible(gluten);
    await tester.tap(gluten);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-profile')));
    await tester.pumpAndSettle();

    final saved = app.profiles.members.single;
    expect(saved.alias, 'Ola');
    expect(saved.subjectType, ProfileSubjectType.partner);
    expect(saved.id, startsWith('m-'));
    expect(saved.restrictions.single.id, 'en:gluten');
    expect(find.byKey(ValueKey('person-${saved.id}')), findsOneWidget);
    expect(find.text('Partner'), findsOneWidget);

    app.router.go('/home');
    await tester.pumpAndSettle();
    expect(find.text('Checking for'), findsOneWidget);
    expect(find.text('Everyone (2)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('removing a family member asks first and stops checking them', (
    tester,
  ) async {
    final app = await openApp(tester, 'pl', members: [zosia()]);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('person-m-zosia')));
    await tester.pumpAndSettle();
    expect(find.text('Edytuj osobę'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('remove-person')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Usunąć Zosia'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Usuń'));
    await tester.pumpAndSettle();
    expect(app.profiles.members, isEmpty);
    expect(find.byKey(const ValueKey('person-m-zosia')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a scan is checked for the chosen people and shows each verdict',
    (tester) async {
      final app = await openApp(tester, 'en', members: [zosia()]);
      expect(find.text('Everyone (2)'), findsOneWidget);
      unawaited(app.router.push('/scan/ingredients'));
      await tester.pumpAndSettle();
      expect(find.text('Checking for: Everyone (2)'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('ingredient-text')),
        'Ingredients: oats, peanuts. May contain milk.',
      );
      await tester.pumpAndSettle();
      final confirm = find.byKey(const ValueKey('complete-label-confirmation'));
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      final analyze = find.byKey(const ValueKey('analyze-ingredients'));
      await tester.ensureVisible(analyze);
      await tester.pumpAndSettle();
      await tester.tap(analyze);
      await tester.pumpAndSettle();

      expect(find.byType(ResultScreen), findsOneWidget);
      final result = tester
          .widget<ResultScreen>(find.byType(ResultScreen))
          .result;
      expect(result.status, ResultStatus.danger);
      expect(result.checkedFor.map((person) => person.alias), [
        'Test',
        'Zosia',
      ]);
      expect(find.text('Conflict for Zosia'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('person-verdict-m-zosia')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('person-verdict-primary')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('match-owner-m-zosia')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('choosing who will eat narrows the check and is remembered', (
    tester,
  ) async {
    final app = await openApp(tester, 'en', members: [zosia()]);
    await tester.tap(find.byKey(const ValueKey('checking-for')));
    await tester.pumpAndSettle();
    expect(find.text('Who will eat it?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('choose-primary')));
    await tester.pumpAndSettle();
    // The last remaining person cannot be unticked.
    final last = tester.widget<CheckboxListTile>(
      find.byKey(const ValueKey('choose-m-zosia')),
    );
    expect(last.onChanged, isNull);
    await tester.tap(find.byKey(const ValueKey('confirm-who')));
    await tester.pumpAndSettle();
    expect(find.text('Zosia'), findsOneWidget);
    expect(find.text('Everyone (2)'), findsNothing);
    final saved = (await SharedPreferences.getInstance()).getStringList(
      'household_selection_v1:local',
    );
    expect(saved, ['m-zosia']);

    unawaited(app.router.push('/scan/ingredients'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('ingredient-text')),
      'Ingredients: oats, milk.',
    );
    await tester.pumpAndSettle();
    final confirm = find.byKey(const ValueKey('complete-label-confirmation'));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    final analyze = find.byKey(const ValueKey('analyze-ingredients'));
    await tester.ensureVisible(analyze);
    await tester.pumpAndSettle();
    await tester.tap(analyze);
    await tester.pumpAndSettle();
    final result = tester
        .widget<ResultScreen>(find.byType(ResultScreen))
        .result;
    // Milk is only the account owner's allergen, who was not selected.
    expect(result.status, ResultStatus.noConflictDetected);
    expect(result.checkedFor.single.alias, 'Zosia');
    expect(tester.takeException(), isNull);
  });

  testWidgets('the scanner lets the user change who it checks for', (
    tester,
  ) async {
    final app = await openApp(tester, 'en', members: [zosia()]);
    unawaited(app.router.push('/scan/ingredients'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('checking-for-picker')));
    await tester.pumpAndSettle();
    expect(find.text('Who will eat it?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('choose-primary')));
    await tester.tap(find.byKey(const ValueKey('confirm-who')));
    await tester.pumpAndSettle();
    expect(find.text('Checking for: Zosia'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('each person shows their outcome once, with a way home', (
    tester,
  ) async {
    final app = await openApp(tester, 'en', members: [zosia()]);
    final now = DateTime.now();
    final result = ScanResult(
      id: 'unknown-barcode',
      source: ScanSource.barcode,
      status: ResultStatus.inconclusive,
      product: const ProductInfo(barcode: '5900000000000'),
      evidence: const [],
      matches: const [],
      quality: const DataQuality(isComplete: false),
      createdAt: now,
      expiresAt: now.add(const Duration(days: 1)),
      checkedFor: const [
        CheckedPerson(
          id: 'primary',
          alias: 'Test',
          subjectType: ProfileSubjectType.self,
        ),
        CheckedPerson(
          id: 'm-zosia',
          alias: 'Zosia',
          subjectType: ProfileSubjectType.child,
        ),
      ],
    );
    unawaited(app.router.push('/result', extra: result));
    await tester.pumpAndSettle();
    for (final id in ['primary', 'm-zosia']) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('person-verdict-$id')),
          matching: find.text('Unable to determine'),
        ),
        findsOneWidget,
      );
    }
    final home = find.byKey(const ValueKey('back-to-home'));
    await tester.ensureVisible(home);
    expect(find.text('Back to home'), findsOneWidget);
    await tester.tap(home);
    await tester.pumpAndSettle();
    expect(app.router.state.uri.path, '/home');
  });
}
