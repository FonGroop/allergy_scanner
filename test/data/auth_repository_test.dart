import 'package:allergy_scanner/data/repositories/auth_repositories.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

void main() {
  test(
    'Google links the native credential to the existing guest UID',
    () async {
      final user = TestUser();
      final auth = TestAuth(user);
      final credential = GoogleAuthProvider.credential(idToken: 'test-token');
      final repository = FirebaseAuthRepository(
        auth: auth,
        appCheck: TestAppCheck(),
        googleCredential: () async => credential,
      );
      await repository.linkGoogle();
      expect(user.credentials.single, same(credential));
      expect(auth.currentUser, same(user));
      expect(auth.anonymousSignIns, 0);
      expect(await repository.ensureAnonymousSession(), 'guest-uid');
    },
  );

  test(
    'email linking initializes a missing session and preserves it',
    () async {
      final auth = TestAuth(null);
      final repository = FirebaseAuthRepository(
        auth: auth,
        appCheck: TestAppCheck(),
      );
      await repository.linkEmailPassword('test@example.com', 'test-password');
      expect(auth.anonymousSignIns, 1);
      expect(auth.currentUser!.credentials.single.providerId, 'password');
      expect(await repository.ensureAnonymousSession(), 'guest-uid');
    },
  );

  for (final code in [
    GoogleSignInExceptionCode.canceled,
    GoogleSignInExceptionCode.clientConfigurationError,
  ]) {
    test('Google $code does not change or link the guest account', () async {
      final user = TestUser();
      final auth = TestAuth(user);
      final repository = FirebaseAuthRepository(
        auth: auth,
        appCheck: TestAppCheck(),
        googleCredential: () async => throw GoogleSignInException(code: code),
      );
      await expectLater(
        repository.linkGoogle(),
        throwsA(
          isA<FirebaseAuthException>().having(
            (e) => e.code,
            'code',
            code == GoogleSignInExceptionCode.canceled
                ? 'canceled'
                : 'operation-not-allowed',
          ),
        ),
      );
      expect(auth.currentUser, same(user));
      expect(user.credentials, isEmpty);
    });
  }

  test(
    'an already-used Google credential never silently switches accounts',
    () async {
      final user = TestUser()
        ..error = FirebaseAuthException(code: 'credential-already-in-use');
      final auth = TestAuth(user);
      final repository = FirebaseAuthRepository(
        auth: auth,
        appCheck: TestAppCheck(),
        googleCredential: () async =>
            GoogleAuthProvider.credential(idToken: 'test-token'),
      );
      await expectLater(
        repository.linkGoogle(),
        throwsA(
          isA<FirebaseAuthException>().having(
            (e) => e.code,
            'code',
            'credential-already-in-use',
          ),
        ),
      );
      expect(auth.currentUser, same(user));
    },
  );
}

class TestAuth implements FirebaseAuth {
  TestAuth(this.currentUser);
  @override
  TestUser? currentUser;
  int anonymousSignIns = 0;
  @override
  Future<UserCredential> signInAnonymously() async {
    anonymousSignIns++;
    currentUser = TestUser();
    return TestUserCredential(currentUser!);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestUser implements User {
  final credentials = <AuthCredential>[];
  Object? error;
  @override
  String get uid => 'guest-uid';
  @override
  Future<UserCredential> linkWithCredential(AuthCredential credential) async {
    if (error != null) throw error!;
    credentials.add(credential);
    return TestUserCredential(this);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestUserCredential implements UserCredential {
  TestUserCredential(this.user);
  @override
  final User user;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestAppCheck implements FirebaseAppCheck {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
