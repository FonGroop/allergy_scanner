import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/ui/allergy_scanner_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

void main() {
  late MemoryProfileRepository profiles;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    profiles = MemoryProfileRepository();
  });

  AppDependencies dependencies() => AppDependencies(
    environment: const AppEnvironment(
      name: 'test',
      apiBaseUrl: '',
      firebaseEnabled: false,
    ),
    authRepository: FakeAuthRepository(),
    profileRepository: profiles,
    scanRepository: LocalScanRepository(),
    ocrService: FakeOcrService(),
  );

  testWidgets('onboarding creates a profile and reaches the real home', (
    tester,
  ) async {
    await tester.pumpWidget(AllergyScannerApp(dependencies: dependencies()));
    await tester.pumpAndSettle();

    expect(find.text('Utwórz profil bezpieczeństwa'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.drag(find.byType(ListView), const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('continue-onboarding')));
    await tester.pumpAndSettle();

    expect(find.text('Profil bezpieczeństwa'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Ja');
    await tester.ensureVisible(find.text('Mleko'));
    await tester.tap(find.text('Mleko'));
    await tester.scrollUntilVisible(
      find.text('Zapisz profil'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zapisz profil'));
    await tester.pumpAndSettle();

    expect(find.text('Skaner Alergenów'), findsOneWidget);
    expect(find.text('Ja'), findsOneWidget);
    expect(find.text('Mleko'), findsOneWidget);
  });

  testWidgets(
    'complete manual label with milk produces danger and disclaimer',
    (tester) async {
      await tester.pumpWidget(AllergyScannerApp(dependencies: dependencies()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.drag(find.byType(ListView), const Offset(0, -320));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('continue-onboarding')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Ja');
      await tester.ensureVisible(find.text('Mleko'));
      await tester.tap(find.text('Mleko'));
      await tester.scrollUntilVisible(
        find.text('Zapisz profil'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zapisz profil'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Skanuj listę składników'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'Składniki: woda, kazeina, sól.',
      );
      await tester.ensureVisible(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).first);
      await tester.ensureVisible(find.text('Analizuj składniki'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analizuj składniki'));
      await tester.pumpAndSettle();

      expect(find.text('Wykryto konflikt'), findsOneWidget);
      expect(
        find.text(
          'Przed spożyciem produktu zawsze sprawdź etykietę na opakowaniu.',
        ),
        findsOneWidget,
      );
    },
  );
}
