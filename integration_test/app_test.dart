import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/repositories/repositories.dart';
import 'package:allergy_scanner/ui/allergy_scanner_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('adult can create a profile and detect milk in a manual label', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final dependencies = AppDependencies(
      environment: const AppEnvironment(
        name: 'test',
        apiBaseUrl: '',
        firebaseEnabled: false,
      ),
      authRepository: _FakeAuthRepository(),
      profileRepository: _MemoryProfileRepository(),
      scanRepository: LocalScanRepository(),
      ocrService: _FakeOcrService(),
    );

    await tester.pumpWidget(AllergyScannerApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    Future<void> reveal(String key) async {
      await tester.scrollUntilVisible(
        find.byKey(ValueKey(key)),
        180,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
    }

    await reveal('adult-consent');
    await tester.tap(find.byKey(const ValueKey('adult-consent')));
    await tester.pump();
    await reveal('health-data-consent');
    await tester.tap(find.byKey(const ValueKey('health-data-consent')));
    await tester.pump();
    await reveal('continue-onboarding');
    await tester.tap(find.byKey(const ValueKey('continue-onboarding')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-alias')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('profile-alias')), 'Ja');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await reveal('allergen-en:milk');
    await tester.tap(find.byKey(const ValueKey('allergen-en:milk')));
    await reveal('save-profile');
    await tester.tap(find.byKey(const ValueKey('save-profile')));
    await tester.pumpAndSettle();

    expect(find.text('Skaner Alergenów'), findsOneWidget);
    expect(find.text('Ja'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('scan-label-action')));
    await tester.pumpAndSettle();
    await reveal('ingredient-text');
    await tester.enterText(
      find.byKey(const ValueKey('ingredient-text')),
      'Składniki: woda, kazeina, sól.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await reveal('complete-label-confirmation');
    await tester.tap(find.byKey(const ValueKey('complete-label-confirmation')));
    await reveal('analyze-ingredients');
    await tester.tap(find.byKey(const ValueKey('analyze-ingredients')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('result-danger')), findsOneWidget);
    expect(find.text('Wykryto konflikt'), findsOneWidget);
    expect(find.textContaining('kazeina'), findsOneWidget);
  });
}

class _MemoryProfileRepository implements ProfileRepository {
  SafetyProfile? profile;
  ConsentRecord? consent;

  List<SafetyProfile> members = [];

  @override
  Future<List<SafetyProfile>> loadMembers() async => [...members];

  @override
  Future<void> saveMember(SafetyProfile value) async => members = [
    for (final item in members)
      if (item.id != value.id) item,
    value,
  ];

  @override
  Future<void> deleteMember(String id) async => members = [
    for (final item in members)
      if (item.id != id) item,
  ];

  @override
  Future<void> deletePrimaryProfile() async => profile = null;

  @override
  Future<SafetyProfile?> loadPrimaryProfile() async => profile;

  @override
  Future<ConsentRecord?> loadConsent() async => consent;

  @override
  Future<void> saveConsent(ConsentRecord value) async => consent = value;

  @override
  Future<void> savePrimaryProfile(SafetyProfile value) async => profile = value;
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<void> signOut() async {}
  @override
  Future<void> createEmailPassword(String email, String password) async {}
  @override
  Future<void> signInEmailPassword(String email, String password) async {}
  @override
  Future<void> signInGoogle() async {}
  @override
  Future<void> signInApple() async {}
  @override
  AccountDetails get account => const AccountDetails();
  @override
  Future<void> sendPasswordReset({String? email}) async {}

  @override
  bool get isAnonymous => true;

  @override
  Future<String?> appCheckToken() async => null;

  @override
  Future<void> deleteAccount() async {}

  @override
  Future<String> ensureAnonymousSession() async => 'integration-user';

  @override
  Future<String?> idToken() async => null;

  @override
  Future<void> linkApple() async {}

  @override
  Future<void> linkEmailPassword(String email, String password) async {}

  @override
  Future<void> linkGoogle() async {}
}

class _FakeOcrService implements OcrService {
  @override
  Future<OcrDocument> recognize(String imagePath) async => const OcrDocument(
    fullText: 'Ingredients: milk.',
    lines: ['Ingredients: milk.'],
    detectedLanguages: ['en'],
    engine: 'Integration fixture',
  );
}
