import 'dart:math';

import 'package:allergy_scanner/data/repositories/auth_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/data/services/firebase_bootstrap.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'native email registration keeps guest UID and supports password authentication',
    (tester) async {
      await tester.runAsync(() async {
        expect(
          await FirebaseBootstrap.initialize(AppEnvironment.fromDefines()),
          isTrue,
        );
        final mainUid = FirebaseAuth.instance.currentUser?.uid;
        // A separate Firebase app keeps the installed user's account untouched.
        final app = await Firebase.initializeApp(
          name: 'auth-regression-${DateTime.now().microsecondsSinceEpoch}',
          options: Firebase.app().options,
        );
        final auth = FirebaseAuth.instanceFor(app: app);
        final repository = FirebaseAuthRepository(auth: auth);
        final random = Random.secure();
        final suffix = List.generate(
          16,
          (_) => random.nextInt(16).toRadixString(16),
        ).join();
        final email = 'auth-regression-$suffix@example.invalid';
        final password = List.generate(
          32,
          (_) => random.nextInt(36).toRadixString(36),
        ).join();
        try {
          final guestUid = await repository.ensureAnonymousSession();
          await repository.linkEmailPassword(email, password);
          expect(auth.currentUser?.uid == guestUid, isTrue);
          expect(repository.isAnonymous, isFalse);
          expect(
            auth.currentUser?.providerData.any(
              (p) => p.providerId == 'password',
            ),
            isTrue,
          );
          await auth.signOut();
          final signedIn = await auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          expect(signedIn.user?.uid == guestUid, isTrue);
          expect(FirebaseAuth.instance.currentUser?.uid == mainUid, isTrue);
        } finally {
          // Delete only the account created in this isolated Firebase instance.
          await auth.currentUser?.delete();
          await auth.signOut();
          await app.delete();
        }
      });
    },
    skip: !const bool.fromEnvironment('RUN_LIVE_AUTH_TESTS'),
  );
}
