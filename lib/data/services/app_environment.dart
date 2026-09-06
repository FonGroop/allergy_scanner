import 'package:firebase_core/firebase_core.dart';

class AppEnvironment {
  const AppEnvironment({
    required this.name,
    required this.apiBaseUrl,
    required this.firebaseEnabled,
  });

  final String name;
  final String apiBaseUrl;
  final bool firebaseEnabled;

  static AppEnvironment fromDefines() {
    const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
    const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
    return const AppEnvironment(
      name: String.fromEnvironment('APP_ENV', defaultValue: 'development'),
      apiBaseUrl: apiBaseUrl,
      firebaseEnabled: firebaseApiKey != '',
    );
  }

  FirebaseOptions? firebaseOptions() {
    if (!firebaseEnabled) return null;
    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const appId = String.fromEnvironment('FIREBASE_APP_ID');
    const messagingSenderId = String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
    );
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
    return const FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      storageBucket: storageBucket == '' ? null : storageBucket,
    );
  }
}
