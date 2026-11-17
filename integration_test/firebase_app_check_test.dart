import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/data/services/firebase_bootstrap.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('iPhone debug build obtains a fresh Firebase App Check token', (
    tester,
  ) async {
    expect(kDebugMode, isTrue, reason: 'Run with --debug.');
    const debugToken = String.fromEnvironment('FIREBASE_APP_CHECK_DEBUG_TOKEN');
    expect(
      debugToken.isNotEmpty,
      isTrue,
      reason: 'Use the private config/device-test.ios.json configuration.',
    );
    await tester.runAsync(() async {
      final initialized = await FirebaseBootstrap.initialize(
        AppEnvironment.fromDefines(),
      );
      expect(initialized, isTrue);
      final token = await FirebaseAppCheck.instance
          .getToken(true)
          .timeout(const Duration(seconds: 45));
      // Do not include the credential in test output, even on failure.
      expect(token?.isNotEmpty, isTrue);
    });
  });
}
