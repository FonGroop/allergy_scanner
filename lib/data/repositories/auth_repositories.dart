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
  String? get email => _auth.currentUser?.email;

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
  Future<void> linkGoogle() async {
    final user = await _linkingUser();
    if (kIsWeb) {
      await user.linkWithPopup(GoogleAuthProvider());
      return;
    }
    try {
      final credential = await _googleCredential();
      // Link, rather than sign in, so the UID owning profile/history is retained.
      await user.linkWithCredential(credential);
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
  String? get email => null;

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
