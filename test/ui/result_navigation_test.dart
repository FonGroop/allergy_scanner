import 'dart:async';
import 'dart:convert';

import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/ui/allergy_scanner_app.dart';
import 'package:allergy_scanner/ui/app_view_model.dart';
import 'package:allergy_scanner/ui/features/home/home_screen.dart';
import 'package:allergy_scanner/ui/features/result/result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final source in ['barcode', 'ingredients']) {
    testWidgets('$source result survives refresh and route restoration', (
      tester,
    ) async {
      final router = await _openApp(tester, LocalScanRepository());
      unawaited(router.push('/scan/$source'));
      await tester.pumpAndSettle();

      if (source == 'barcode') {
        await tester.enterText(find.byType(TextField), '5901234123457');
        await tester.tap(find.byKey(const ValueKey('submit-barcode')));
      } else {
        await tester.enterText(
          find.byKey(const ValueKey('ingredient-text')),
          'milk, oats',
        );
        await tester.pumpAndSettle();
        final analyze = find.byKey(const ValueKey('analyze-ingredients'));
        await tester.ensureVisible(analyze);
        await tester.pumpAndSettle();
        await tester.tap(analyze);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ResultScreen), findsOneWidget);

      final result = tester
          .widget<ResultScreen>(find.byType(ResultScreen))
          .result;
      await _refreshAndRestore(tester, router, result);
    });
  }

  testWidgets(
    'OCR results expose analyzed ingredients, traces and the suggested reading',
    (tester) async {
      final repo = LocalScanRepository();
      final router = await _openApp(tester, repo);
      const trace = IngredientEvidence(
        text: 'm1eko',
        location: EvidenceLocation.traceStatement,
      );
      final now = DateTime.now().toUtc();
      final result = ScanResult(
        id: 'ocr-reading',
        source: ScanSource.labelOcr,
        status: ResultStatus.caution,
        product: const ProductInfo(),
        quality: const DataQuality(isComplete: false),
        createdAt: now,
        expiresAt: now.add(const Duration(days: 1)),
        evidence: const [
          IngredientEvidence(
            text: 'sól',
            location: EvidenceLocation.mainIngredient,
          ),
          trace,
        ],
        matches: const [
          RestrictionMatch(
            strength: MatchStrength.ambiguous,
            restriction: Restriction(
              id: 'en:milk',
              displayName: 'Milk',
              kind: RestrictionKind.euAllergen,
            ),
            evidence: IngredientEvidence(
              text: 'mleko',
              sourceSpan: 'm1eko',
              location: EvidenceLocation.traceStatement,
            ),
          ),
        ],
      );
      router.go('/result', extra: result);
      await tester.pumpAndSettle();
      expect(find.text('Możliwy odczyt · mleko'), findsOneWidget);
      expect(find.text('Tekst etykiety użyty w analizie'), findsOneWidget);
      expect(find.text('sól'), findsOneWidget);
      // The quote in the match card and in the highlighted label text.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('match-en:milk')),
          matching: find.text('m1eko'),
        ),
        findsOneWidget,
      );
      expect(find.text('m1eko'), findsNWidgets(2));
    },
  );

  testWidgets('history result survives refresh and route restoration', (
    tester,
  ) async {
    final repository = LocalScanRepository();
    final now = DateTime.now().toUtc();
    final result = ScanResult(
      id: 'history-result',
      source: ScanSource.barcode,
      status: ResultStatus.inconclusive,
      product: const ProductInfo(name: 'Route test product'),
      evidence: const [],
      matches: const [],
      quality: const DataQuality(isComplete: false),
      createdAt: now,
      expiresAt: now.add(const Duration(days: 365)),
    );
    await repository.saveResult(result);
    final router = await _openApp(tester, repository);
    router.go('/history');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Route test product'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ResultScreen), findsOneWidget);
    await _refreshAndRestore(tester, router, result);

    final scanLabel = find.text('Skanuj listę składników');
    await tester.ensureVisible(scanLabel);
    await tester.tap(scanLabel);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ingredient-text')), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(HistoryScreen), findsOneWidget);
    expect(find.text('Route test product'), findsOneWidget);
  });
}

Future<GoRouter> _openApp(
  WidgetTester tester,
  LocalScanRepository repository,
) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final profileRepository = MemoryProfileRepository()
    ..profile = const SafetyProfile(
      subjectType: ProfileSubjectType.self,
      alias: 'Test profile',
    )
    ..consent = ConsentRecord(
      version: '2026-08',
      acceptedAt: DateTime.now().toUtc(),
      adultConfirmed: true,
      healthDataConsent: true,
    );
  await tester.pumpWidget(
    AllergyScannerApp(
      dependencies: AppDependencies(
        environment: const AppEnvironment(
          name: 'test',
          apiBaseUrl: '',
          firebaseEnabled: false,
        ),
        authRepository: FakeAuthRepository(),
        profileRepository: profileRepository,
        scanRepository: repository,
        ocrService: FakeOcrService(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return GoRouter.of(tester.element(find.byType(HomeScreen)));
}

Future<void> _refreshAndRestore(
  WidgetTester tester,
  GoRouter router,
  ScanResult expected,
) async {
  // History synchronization notifies the router while the result is open.
  await tester
      .element(find.byType(ResultScreen))
      .read<AppViewModel>()
      .refreshHistory();
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  expect(
    tester.widget<ResultScreen>(find.byType(ResultScreen)).result,
    expected,
  );

  // Exercise the actual router codec, including nested model serialization.
  final information = router.routeInformationParser.restoreRouteInformation(
    router.routerDelegate.currentConfiguration,
  )!;
  final restored = await router.routeInformationParser
      .parseRouteInformationWithDependencies(
        RouteInformation(
          uri: information.uri,
          state: jsonDecode(jsonEncode(information.state)),
        ),
        tester.element(find.byType(ResultScreen)),
      );
  await router.routerDelegate.setNewRoutePath(restored);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  expect(
    tester.widget<ResultScreen>(find.byType(ResultScreen)).result,
    expected,
  );
}
