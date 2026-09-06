import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/allergy_models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firestore_json.dart';

class LocalProfileRepository implements ProfileRepository {
  static const _profileKey = 'primary_profile_v1';
  static const _consentKey = 'consent_v1';

  @override
  Future<SafetyProfile?> loadPrimaryProfile() async {
    final raw = (await SharedPreferences.getInstance()).getString(_profileKey);
    return raw == null
        ? null
        : SafetyProfile.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  @override
  Future<void> savePrimaryProfile(SafetyProfile profile) async {
    await (await SharedPreferences.getInstance()).setString(
      _profileKey,
      jsonEncode(profile.toJson()),
    );
  }

  @override
  Future<void> deletePrimaryProfile() async {
    await (await SharedPreferences.getInstance()).remove(_profileKey);
  }

  @override
  Future<ConsentRecord?> loadConsent() async {
    final raw = (await SharedPreferences.getInstance()).getString(_consentKey);
    return raw == null
        ? null
        : ConsentRecord.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  @override
  Future<void> saveConsent(ConsentRecord consent) async {
    await (await SharedPreferences.getInstance()).setString(
      _consentKey,
      jsonEncode(consent.toJson()),
    );
  }
}

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({required this.uid, FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get _profile =>
      _firestore.doc('users/$uid/profiles/primary');
  DocumentReference<Map<String, dynamic>> get _consent =>
      _firestore.doc('users/$uid/consents/2026-08');

  @override
  Future<SafetyProfile?> loadPrimaryProfile() async {
    final snapshot = await _profile.get();
    return snapshot.data() == null
        ? null
        : SafetyProfile.fromJson(firestoreJson(snapshot.data()!));
  }

  @override
  Future<void> savePrimaryProfile(SafetyProfile profile) {
    final data = profile.toJson();
    if (profile.updatedAt != null) {
      data['updatedAt'] = Timestamp.fromDate(profile.updatedAt!);
    }
    return _profile.set(data);
  }

  @override
  Future<void> deletePrimaryProfile() => _profile.delete();

  @override
  Future<ConsentRecord?> loadConsent() async {
    final snapshot = await _consent.get();
    return snapshot.data() == null
        ? null
        : ConsentRecord.fromJson(firestoreJson(snapshot.data()!));
  }

  @override
  Future<void> saveConsent(ConsentRecord consent) {
    final data = consent.toJson();
    data['acceptedAt'] = Timestamp.fromDate(consent.acceptedAt);
    return _consent.set(data);
  }
}
