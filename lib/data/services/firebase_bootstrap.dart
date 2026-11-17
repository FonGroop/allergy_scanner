import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'app_environment.dart';

class FirebaseBootstrap {
  const FirebaseBootstrap._();

  static Future<bool> initialize(AppEnvironment environment) async {
    final options = environment.firebaseOptions();
    if (options == null) return false;

    await Firebase.initializeApp(options: options);
    const debugToken = String.fromEnvironment('FIREBASE_APP_CHECK_DEBUG_TOKEN');
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider(
              debugToken: debugToken == '' ? null : debugToken,
            )
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    return true;
  }
}
