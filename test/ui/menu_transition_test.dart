import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/ui/allergy_scanner_app.dart';
import 'package:allergy_scanner/ui/core/motion/tab_crossfade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

void main() {
  testWidgets(
    'tabs keep navigation, scroll and filters; scanner returns to home',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final profiles = MemoryProfileRepository()
        ..profile = const SafetyProfile(
          alias: 'Me',
          subjectType: ProfileSubjectType.self,
          restrictions: [],
        )
        ..consent = ConsentRecord(
          version: 'test',
          acceptedAt: DateTime.now(),
          adultConfirmed: true,
          healthDataConsent: true,
          guardianConfirmed: false,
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
            profileRepository: profiles,
            scanRepository: LocalScanRepository(),
            ocrService: FakeOcrService(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final navigation = tester.element(find.byType(NavigationBar));
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      final homeScroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final offset = homeScroll.position.pixels;
      await tester.tap(find.byType(NavigationDestination).at(1));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('history-search')),
        'milk',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.tap(find.byType(NavigationDestination).at(2));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(find.byType(NavigationDestination).at(0));
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(NavigationBar)), same(navigation));
      expect(homeScroll.position.pixels, offset);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(NavigationDestination).at(1));
      await tester.pumpAndSettle();
      expect(find.text('milk'), findsOneWidget);
      await tester.tap(find.byType(NavigationDestination).at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('scan-barcode-action')));
      await tester.pumpAndSettle();
      expect(find.text('Skaner kodu kreskowego'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(homeScroll.position.pixels, offset);
    },
  );

  for (final mode in ['normal', 'reduced', 'disabled']) {
    testWidgets('$mode transition timing, focus and input isolation', (
      tester,
    ) async {
      var index = 0;
      var taps = 0;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return MediaQuery(
                data: MediaQueryData(
                  accessibleNavigation: mode == 'reduced',
                  disableAnimations: mode == 'disabled',
                ),
                child: TabCrossfade(
                  index: index,
                  children: [
                    Center(
                      child: TextButton(
                        onPressed: () => taps++,
                        child: const Text('one'),
                      ),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: () => taps += 10,
                        child: const Text('two'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      update(() => index = 1);
      await tester.pump();
      final fades = find.byType(FadeTransition);
      if (mode == 'disabled') {
        expect(tester.widget<FadeTransition>(fades.last).opacity.value, 1);
      } else {
        await tester.pump(const Duration(milliseconds: 40));
        expect(
          tester.widget<FadeTransition>(fades.last).opacity.value,
          inExclusiveRange(0, 1),
        );
        final excludes = tester.widgetList<ExcludeFocus>(
          find.byType(ExcludeFocus),
        );
        expect(excludes.any((widget) => widget.excluding), isTrue);
        await tester.tap(find.text('two'));
        expect(taps, 10);
        await tester.pump(Duration(milliseconds: mode == 'reduced' ? 40 : 140));
        expect(
          tester
              .widget<FadeTransition>(find.byType(FadeTransition).last)
              .opacity
              .value,
          1,
        );
      }
      update(() => index = 0);
      await tester.pumpAndSettle();
      expect(find.text('one'), findsOneWidget);
      expect(find.text('two'), findsNothing);
    });
  }
}
