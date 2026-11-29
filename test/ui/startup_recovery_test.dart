import 'dart:async';
import 'dart:convert';

import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/profile_repositories.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/data/services/backend_client.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/ui/allergy_scanner_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  AppDependencies dependencies(http.Client client) => AppDependencies(
    environment: const AppEnvironment(
      name: 'test',
      apiBaseUrl: 'https://backend.test',
      firebaseEnabled: false,
    ),
    authRepository: FakeAuthRepository(),
    profileRepository: RemoteProfileRepository(
      client: BackendClient(
        baseUrl: 'https://backend.test',
        authRepository: FakeAuthRepository(),
        client: client,
      ),
    ),
    scanRepository: LocalScanRepository(),
    ocrService: FakeOcrService(),
  );

  testWidgets(
    'an unavailable backend can be retried without losing the profile',
    (tester) async {
      var requests = 0;
      final retryResponse = Completer<http.Response>();
      final client = MockClient((request) async {
        requests++;
        if (requests == 1) return http.Response('error code: 523', 523);
        if (request.url.path.startsWith('/v1/consents/')) {
          return retryResponse.future;
        }
        return http.Response(
          jsonEncode(
            const SafetyProfile(
              subjectType: ProfileSubjectType.self,
              alias: 'Existing profile',
            ).toJson(),
          ),
          200,
        );
      });
      await tester.pumpWidget(
        AllergyScannerApp(dependencies: dependencies(client)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nie udało się wczytać profilu'), findsOneWidget);
      expect(
        find.textContaining('Nie można połączyć się z serwerem'),
        findsOneWidget,
      );
      expect(find.textContaining('Instance of'), findsNothing);
      expect(find.textContaining('523'), findsNothing);

      await tester.tap(find.text('Spróbuj ponownie'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // The outgoing error route can remain mounted during its transition.
      for (final button in tester.widgetList<FilledButton>(
        find.byType(FilledButton),
      )) {
        expect(button.onPressed, isNull);
      }
      expect(requests, 2);

      retryResponse.complete(
        http.Response(
          jsonEncode(
            ConsentRecord(
              version: '2026-08',
              acceptedAt: DateTime.utc(2026, 9, 26),
              adultConfirmed: true,
              healthDataConsent: true,
            ).toJson(),
          ),
          200,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Skaner Alergenów'), findsOneWidget);
      expect(find.text('Existing profile'), findsOneWidget);
      expect(find.text('Nie udało się wczytać profilu'), findsNothing);
      // Consent, the owner's profile, then the household members.
      expect(requests, 4);
    },
  );

  testWidgets(
    'repeated failures remain recoverable and never enter onboarding',
    (tester) async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('private server details', 503);
      });
      await tester.pumpWidget(
        AllergyScannerApp(dependencies: dependencies(client)),
      );
      await tester.pumpAndSettle();
      for (var retry = 0; retry < 2; retry++) {
        await tester.tap(find.text('Spróbuj ponownie'));
        await tester.pumpAndSettle();
        expect(find.text('Nie udało się wczytać profilu'), findsOneWidget);
        expect(find.byType(Checkbox), findsNothing);
        expect(find.textContaining('private server details'), findsNothing);
      }
      expect(requests, 3);
    },
  );

  testWidgets('authentication failure shows a safe, actionable explanation', (
    tester,
  ) async {
    await tester.pumpWidget(
      AllergyScannerApp(
        dependencies: dependencies(
          MockClient((_) async => http.Response('private token details', 403)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Nie udało się zweryfikować sesji'),
      findsOneWidget,
    );
    expect(find.textContaining('private token details'), findsNothing);
    expect(find.text('Spróbuj ponownie'), findsOneWidget);
  });
}
