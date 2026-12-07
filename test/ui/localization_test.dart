import 'dart:async';

import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/data/services/account_service.dart';
import 'package:allergy_scanner/domain/catalog/ingredient_vocabulary.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/repositories/repositories.dart';
import 'package:allergy_scanner/ui/allergy_scanner_app.dart';
import 'package:allergy_scanner/ui/core/localization/app_localizations.dart';
import 'package:allergy_scanner/ui/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final language in ['pl', 'en']) {
    testWidgets(
      '$language translates profile, account and email dialog',
      (tester) async {
        final app = await openApp(tester, language);
        final l10n = AppLocalizations(Locale(language));
        expect(
          find.text(
            l10n.restrictionName(
              IngredientVocabulary.byId('en:milk')!.restriction,
            ),
          ),
          findsOneWidget,
        );
        app.router.go('/profile');
        await tester.pumpAndSettle();
        final google = find.text(l10n.text('continueGoogle'));
        await tester.ensureVisible(google);
        expect(google, findsOneWidget);
        expect(
          find.text(l10n.text('continueApple')),
          Theme.of(tester.element(google)).platform == TargetPlatform.android
              ? findsNothing
              : findsOneWidget,
        );
        final email = find.text(l10n.text('createWithEmail'));
        await tester.ensureVisible(email);
        await tester.tap(email);
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(FilledButton, l10n.text('createAccount')),
          findsOneWidget,
        );
        expect(find.text(l10n.text('password')), findsOneWidget);
        expect(find.text(l10n.text('email')), findsOneWidget);
        await tester.tap(find.text(l10n.text('cancel')));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );

    testWidgets(
      '$language displays one allergen card with both evidence locations',
      (tester) async {
        final app = await openApp(tester, language);
        final l10n = AppLocalizations(Locale(language));
        final milk = IngredientVocabulary.byId('en:milk')!.restriction;
        const main = IngredientEvidence(
          text: 'milk',
          canonicalId: 'en:milk',
          location: EvidenceLocation.mainIngredient,
        );
        const trace = IngredientEvidence(
          text: 'mleko',
          sourceSpan: 'mleko',
          location: EvidenceLocation.traceStatement,
        );
        final result = ScanResult(
          id: 'duplicate-history',
          source: ScanSource.barcode,
          status: ResultStatus.danger,
          product: const ProductInfo(source: 'Local rules'),
          evidence: const [main, main, trace],
          matches: [
            for (final evidence in [main, main, trace, trace])
              RestrictionMatch(
                restriction: milk,
                evidence: evidence,
                strength: MatchStrength.canonical,
              ),
          ],
          quality: const DataQuality(
            isComplete: false,
            reasons: [DataQualityReason.missingProductData],
          ),
          createdAt: DateTime.now(),
          expiresAt: DateTime.now().add(const Duration(days: 1)),
        );
        unawaited(app.router.push('/result', extra: result));
        await tester.pumpAndSettle();
        // One card, though the name also appears as its matched fragment.
        expect(find.byKey(ValueKey('match-${milk.id}')), findsOneWidget);
        expect(find.text(l10n.restrictionName(milk)), findsWidgets);
        expect(find.text(l10n.text('mainIngredient')), findsOneWidget);
        expect(find.text(l10n.text('traceStatement')), findsOneWidget);
        expect(find.text(l10n.text('incompleteEvidence')), findsOneWidget);
        expect(find.text('Local rules'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'language switch updates existing profile and survives app restart',
    (tester) async {
      final app = await openApp(tester, 'pl');
      app.router.go('/profile');
      await tester.pumpAndSettle();
      final english = find.text('English');
      await tester.ensureVisible(english);
      await tester.tap(english);
      await tester.pumpAndSettle();
      expect(find.text('Safety profile'), findsOneWidget);
      expect(find.text('Milk'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getString('app_language'),
        'en',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        AllergyScannerApp(dependencies: app.dependencies),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Allergy Scanner'), findsOneWidget);
      expect(find.text('Milk'), findsOneWidget);
    },
  );

  testWidgets('profile editor keeps bilingual custom ingredient after saving', (
    tester,
  ) async {
    final app = await openApp(tester, 'pl');
    app.router.go('/profile/edit');
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.ensureVisible(fields.last);
    await tester.enterText(fields.last, 'cukier');
    await tester.pump();
    await tester.tap(find.byTooltip('Dodaj'));
    await tester.pumpAndSettle();
    await tester.enterText(fields.last, 'sugar');
    await tester.pump();
    await tester.tap(find.byTooltip('Dodaj'));
    await tester.pumpAndSettle();
    expect(find.text('Cukier'), findsOneWidget);
    final save = find.byKey(const ValueKey('save-profile'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    final sugar = app.profiles.profile!.restrictions.where(
      (r) => r.id == 'en:sugar',
    );
    expect(sugar, hasLength(1));
    expect(sugar.single.aliases, containsAll(['cukier', 'sugar']));
    expect(tester.takeException(), isNull);
  });

  testWidgets('saving includes the last ingredient typed in the editor', (
    tester,
  ) async {
    final app = await openApp(tester, 'en');
    app.router.go('/profile/edit');
    await tester.pumpAndSettle();
    final ingredient = find.widgetWithText(TextField, 'Add one ingredient');
    await tester.ensureVisible(ingredient);
    await tester.enterText(ingredient, 'sugar');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('save-profile')));
    await tester.pumpAndSettle();
    expect(
      app.profiles.profile!.restrictions.map((r) => r.id),
      contains('en:sugar'),
    );
  });

  test(
    'known barcode ingredient tags have Polish names and unknown names stay intact',
    () {
      const pl = AppLocalizations(Locale('pl'));
      expect(
        pl.ingredientName('en:wheat-flour', 'wheat flour'),
        'Mąka pszenna',
      );
      expect(
        pl.ingredientName('en:soy-lecithin', 'soy lecithin'),
        'Lecytyna sojowa',
      );
      expect(
        pl.ingredientName('en:unknown', 'Original ingredient'),
        'Original ingredient',
      );
    },
  );

  for (final language in ['pl', 'en']) {
    testWidgets('$language shows typo as possible, preserves original text', (
      tester,
    ) async {
      final app = await openApp(tester, language);
      final l10n = AppLocalizations(Locale(language));
      const evidence = IngredientEvidence(
        text: 'ckier',
        location: EvidenceLocation.mainIngredient,
        sourceSpan: 'ckier',
      );
      final result = ScanResult(
        id: 'typo',
        source: ScanSource.manual,
        status: ResultStatus.caution,
        product: const ProductInfo(),
        evidence: const [evidence],
        matches: [
          RestrictionMatch(
            restriction: IngredientVocabulary.byId('en:sugar')!.restriction,
            evidence: evidence,
            strength: MatchStrength.ambiguous,
          ),
        ],
        quality: const DataQuality(isComplete: true),
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 1)),
      );
      unawaited(app.router.push('/result', extra: result));
      await tester.pumpAndSettle();
      expect(find.text(l10n.text('possibleIngredient')), findsOneWidget);
      expect(find.text('ckier'), findsOneWidget);
      expect(find.text(l10n.text('mainIngredient')), findsNothing);
      expect(find.byIcon(Icons.cancel_outlined), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'a hosted correction shows the original quote as a possible match',
    (tester) async {
      final app = await openApp(tester, 'en');
      const original = IngredientEvidence(
        text: 'm1eko',
        sourceSpan: 'm1eko',
        location: EvidenceLocation.traceStatement,
      );
      final now = DateTime.now();
      final result = ScanResult(
        id: 'hosted-correction',
        source: ScanSource.labelOcr,
        status: ResultStatus.caution,
        product: const ProductInfo(),
        evidence: const [original],
        matches: [
          RestrictionMatch(
            restriction: IngredientVocabulary.byId('en:milk')!.restriction,
            evidence: original.copyWith(text: 'mleko'),
            strength: MatchStrength.ambiguous,
          ),
        ],
        quality: const DataQuality(isComplete: false),
        createdAt: now,
        expiresAt: now.add(const Duration(days: 1)),
      );
      unawaited(app.router.push('/result', extra: result));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('match-en:milk')),
          matching: find.text('m1eko'),
        ),
        findsOneWidget,
      );
      expect(
        find.text(const AppLocalizations(Locale('en')).text('possibleTrace')),
        findsOneWidget,
      );
    },
  );

  testWidgets('scan flow fits a narrow screen with large Polish text', (
    tester,
  ) async {
    const screen = Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = screen;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final platform = tester.binding.platformDispatcher;
    platform.textScaleFactorTestValue = 2;
    platform.platformBrightnessTestValue = Brightness.dark;
    addTearDown(platform.clearTextScaleFactorTestValue);
    addTearDown(platform.clearPlatformBrightnessTestValue);
    final app = await openApp(tester, 'pl', surfaceSize: screen);

    final homeScan = find.byKey(const ValueKey('scan-label-action'));
    await tester.scrollUntilVisible(homeScan, 100);
    await Scrollable.ensureVisible(tester.element(homeScan), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(homeScan);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('ingredient-text')),
      'Składniki: woda, mleko, sól.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final analyze = find.byKey(const ValueKey('analyze-ingredients'));
    await tester.scrollUntilVisible(
      analyze,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(analyze), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(analyze);
    await tester.pumpAndSettle();
    expect(find.text('Wykryto konflikt'), findsOneWidget);

    app.router.pop();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(homeScan, 100);
    expect(homeScan, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('only Polish and English are supported', () {
    expect(AppLocalizations.supportedLocales.map((l) => l.languageCode), [
      'pl',
      'en',
    ]);
  });
}

Future<
  ({
    GoRouter router,
    AppDependencies dependencies,
    MemoryProfileRepository profiles,
  })
>
openApp(
  WidgetTester tester,
  String language, {
  AuthRepository? auth,
  AccountService? accountService,
  Size surfaceSize = const Size(800, 1200),
  List<SafetyProfile> members = const [],
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await (await SharedPreferences.getInstance()).setString(
    'app_language',
    language,
  );
  final profiles = MemoryProfileRepository()
    ..profile = SafetyProfile(
      subjectType: ProfileSubjectType.self,
      alias: 'Test',
      restrictions: [IngredientVocabulary.byId('en:milk')!.restriction],
    )
    ..consent = ConsentRecord(
      version: '2026-08',
      acceptedAt: DateTime.now(),
      adultConfirmed: true,
      healthDataConsent: true,
    )
    ..members = [...members];
  final dependencies = AppDependencies(
    environment: const AppEnvironment(
      name: 'test',
      apiBaseUrl: '',
      firebaseEnabled: false,
    ),
    authRepository: auth ?? FakeAuthRepository(),
    accountService: accountService,
    profileRepository: profiles,
    scanRepository: LocalScanRepository(),
    ocrService: FakeOcrService(),
  );
  await tester.pumpWidget(AllergyScannerApp(dependencies: dependencies));
  await tester.pumpAndSettle();
  return (
    router: GoRouter.of(tester.element(find.byType(HomeScreen))),
    dependencies: dependencies,
    profiles: profiles,
  );
}
