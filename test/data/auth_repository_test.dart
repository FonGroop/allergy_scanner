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

  test('signed-out registration creates an email account directly', () async {
    final auth = TestAuth(null);
    final repository = FirebaseAuthRepository(
      auth: auth,
      appCheck: TestAppCheck(),
    );
    await repository.createEmailPassword('test@example.com', 'test-password');
    expect(auth.createdCredentials, ('test@example.com', 'test-password'));
    expect(auth.anonymousSignIns, 0);
  });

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

  test(
    'email sign-in from a guest session switches to the existing account',
    () async {
      final guest = TestUser();
      final auth = TestAuth(guest);
      final repository = FirebaseAuthRepository(
        auth: auth,
        appCheck: TestAppCheck(),
      );
      expect(repository.isAnonymous, isTrue);
      await repository.signInEmailPassword('test@example.com', 'secret');
      expect(auth.signedInCredentials, ('test@example.com', 'secret'));
      // Signing in never tries to link the existing account to the guest.
      expect(guest.credentials, isEmpty);
      expect(repository.currentUid, 'account-uid');
      expect(repository.isAnonymous, isFalse);
      expect(auth.anonymousSignIns, 0);
    },
  );
}

class TestAuth implements FirebaseAuth {
  TestAuth(this.currentUser);
  @override
  TestUser? currentUser;
  int anonymousSignIns = 0;
  (String, String)? createdCredentials;
  (String, String)? signedInCredentials;

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signedInCredentials = (email, password);
    currentUser = TestUser(uid: 'account-uid', isAnonymous: false);
    return TestUserCredential(currentUser!);
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    createdCredentials = (email, password);
    currentUser = TestUser();
    return TestUserCredential(currentUser!);
  }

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
  TestUser({this.uid = 'guest-uid', this.isAnonymous = true});
  final credentials = <AuthCredential>[];
  Object? error;
  @override
  final String uid;
  @override
  final bool isAnonymous;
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
