import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/ui/app_view_model.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android production provider obtains a fresh Play Integrity token',
    (tester) async {
      expect(defaultTargetPlatform, TargetPlatform.android);
      expect(kDebugMode, isFalse, reason: 'Run this check with --profile.');
      final environment = AppEnvironment.fromDefines();
      expect(environment.firebaseEnabled, isTrue);
      expect(environment.apiBaseUrl, isNotEmpty);
      // Bootstrap installs Crashlytics handlers. Restore the test handlers so a
      // platform failure cannot be recorded as a crash and hidden from the test.
      final flutterErrorHandler = FlutterError.onError;
      final platformErrorHandler = PlatformDispatcher.instance.onError;
      late final AppDependencies dependencies;
      try {
        dependencies = await AppDependencies.create(environment: environment);
      } finally {
        FlutterError.onError = flutterErrorHandler;
        PlatformDispatcher.instance.onError = platformErrorHandler;
      }
      final token = await FirebaseAppCheck.instance
          .getToken(true)
          .timeout(const Duration(seconds: 60));
      // A cached token or debug provider must not mask broken release setup.
      // Never include the token itself in test output.
      expect(token?.isNotEmpty, isTrue);

      final viewModel = AppViewModel(dependencies);
      try {
        await viewModel.initialize();
        expect(viewModel.loadState, AppLoadState.ready);
        expect(viewModel.error, isNull);
      } finally {
        viewModel.dispose();
      }
    },
  );
}
