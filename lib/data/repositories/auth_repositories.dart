import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/repositories.dart';

class FirebaseAuthRepository implements AuthRepository, AccountIdentity {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseAppCheck? appCheck,
    Future<OAuthCredential> Function()? googleCredential,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _appCheck = appCheck ?? FirebaseAppCheck.instance,
       _googleCredential = googleCredential ?? _nativeGoogleCredential;

  final FirebaseAuth _auth;
  final FirebaseAppCheck _appCheck;
  final Future<OAuthCredential> Function() _googleCredential;
  static Future<void>? _googleInitialization;

  static Future<OAuthCredential> _nativeGoogleCredential() async {
    final google = GoogleSignIn.instance;
    try {
      await (_googleInitialization ??= google.initialize());
    } catch (_) {
      _googleInitialization = null;
      rethrow;
    }
    final account = await google.authenticate();
    final token = account.authentication.idToken;
    if (token == null) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    return GoogleAuthProvider.credential(idToken: token);
  }

  Future<User> _linkingUser() async {
    await ensureAnonymousSession();
    return _auth.currentUser!;
  }

  @override
  bool get isAnonymous => _auth.currentUser?.isAnonymous ?? true;

  @override
  AccountDetails get account {
    final user = _auth.currentUser;
    if (user == null) return const AccountDetails();
    return AccountDetails(
      email: user.email,
      displayName: user.displayName,
      methods: {
        for (final provider in user.providerData)
          ?switch (provider.providerId) {
            'password' => SignInMethod.email,
            'google.com' => SignInMethod.google,
            'apple.com' => SignInMethod.apple,
            _ => null,
          },
      },
      createdAt: user.metadata.creationTime,
    );
  }

  @override
  Future<void> sendPasswordReset({String? email}) async {
    final address = email ?? _auth.currentUser?.email;
    if (address == null) throw FirebaseAuthException(code: 'missing-email');
    await _auth.sendPasswordResetEmail(email: address);
  }

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Stream<String?> get uidChanges =>
      _auth.authStateChanges().map((user) => user?.uid).distinct();

  Future<String>? _signIn;

  @override
  Future<String> ensureAnonymousSession() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    if (_signIn case final pending?) return pending;
    final pending = _auth.signInAnonymously().then(
      (result) => result.user!.uid,
    );
    _signIn = pending;
    try {
      return await pending;
    } finally {
      _signIn = null;
    }
  }

  @override
  Future<String?> idToken() async => _auth.currentUser?.getIdToken();

  @override
  Future<String?> appCheckToken() => _appCheck.getToken();

  @override
  Future<void> linkEmailPassword(String email, String password) async {
    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );
    final user = await _linkingUser();
    await user.linkWithCredential(credential);
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> createEmailPassword(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<void> signInEmailPassword(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> signInApple() async {
    if (kIsWeb) {
      await _auth.signInWithPopup(AppleAuthProvider());
    } else {
      await _auth.signInWithProvider(AppleAuthProvider());
    }
  }

  @override
  Future<void> signInGoogle() async {
    if (kIsWeb) {
      await _auth.signInWithPopup(GoogleAuthProvider());
    } else {
      await _auth.signInWithCredential(await _getGoogleCredential());
    }
  }

  @override
  Future<void> linkGoogle() async {
    final user = await _linkingUser();
    if (kIsWeb) {
      await user.linkWithPopup(GoogleAuthProvider());
      return;
    }
    await user.linkWithCredential(await _getGoogleCredential());
  }

  Future<OAuthCredential> _getGoogleCredential() async {
    try {
      return await _googleCredential();
    } on GoogleSignInException catch (error) {
      throw FirebaseAuthException(
        code: switch (error.code) {
          GoogleSignInExceptionCode.canceled => 'canceled',
          GoogleSignInExceptionCode.clientConfigurationError ||
          GoogleSignInExceptionCode.providerConfigurationError ||
          GoogleSignInExceptionCode.uiUnavailable => 'operation-not-allowed',
          _ => 'google-sign-in-failed',
        },
      );
    }
  }

  @override
  Future<void> linkApple() async {
    final user = await _linkingUser();
    if (kIsWeb) {
      await user.linkWithPopup(AppleAuthProvider());
    } else {
      await user.linkWithProvider(AppleAuthProvider());
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } on FirebaseAuthException catch (error) {
      if (!{
        'user-not-found',
        'user-token-expired',
        'invalid-user-token',
      }.contains(error.code)) {
        rethrow;
      }
      await _auth.signOut();
    }
  }
}

class LocalAuthRepository implements AuthRepository {
  static const _uidKey = 'local_anonymous_uid';
  final Uuid _uuid = const Uuid();

  @override
  bool get isAnonymous => true;

  @override
  AccountDetails get account => const AccountDetails();

  @override
  Future<void> sendPasswordReset({String? email}) async =>
      throw UnsupportedError('Local guest session');

  @override
  Future<void> signOut() async => throw UnsupportedError('Local guest session');
  @override
  Future<void> signInApple() => linkApple();
  @override
  Future<void> signInGoogle() => linkGoogle();
  @override
  Future<void> createEmailPassword(String email, String password) =>
      linkEmailPassword(email, password);
  @override
  Future<void> signInEmailPassword(String email, String password) =>
      linkEmailPassword(email, password);

  @override
  Future<String> ensureAnonymousSession() async {
    final preferences = await SharedPreferences.getInstance();
    final existing = preferences.getString(_uidKey);
    if (existing != null) return existing;
    final uid = _uuid.v4();
    await preferences.setString(_uidKey, uid);
    return uid;
  }

  @override
  Future<String?> idToken() async => null;

  @override
  Future<String?> appCheckToken() async => null;

  @override
  Future<void> linkEmailPassword(String email, String password) async {
    throw UnsupportedError('Firebase is not configured for this build.');
  }

  @override
  Future<void> linkGoogle() async {
    throw UnsupportedError('Firebase is not configured for this build.');
  }

  @override
  Future<void> linkApple() async {
    throw UnsupportedError('Firebase is not configured for this build.');
  }

  @override
  Future<void> deleteAccount() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_uidKey);
  }
}
