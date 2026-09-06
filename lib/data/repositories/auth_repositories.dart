import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/repositories.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseAppCheck? appCheck})
    : _auth = auth ?? FirebaseAuth.instance,
      _appCheck = appCheck ?? FirebaseAppCheck.instance;

  final FirebaseAuth _auth;
  final FirebaseAppCheck _appCheck;

  @override
  bool get isAnonymous => _auth.currentUser?.isAnonymous ?? true;

  @override
  String? get email => _auth.currentUser?.email;

  @override
  Future<String> ensureAnonymousSession() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    return (await _auth.signInAnonymously()).user!.uid;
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
    await _auth.currentUser!.linkWithCredential(credential);
  }

  @override
  Future<void> linkGoogle() async {
    await _auth.currentUser!.linkWithProvider(GoogleAuthProvider());
  }

  @override
  Future<void> linkApple() async {
    await _auth.currentUser!.linkWithProvider(AppleAuthProvider());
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
