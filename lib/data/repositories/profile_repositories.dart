import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/allergy_models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/backend_client.dart';

class LocalProfileRepository implements ProfileRepository {
  static const _profileKey = 'primary_profile_v1';
  static const _consentKey = 'consent_v1';
  static const _membersKey = 'household_members_v1';

  @override
  Future<List<SafetyProfile>> loadMembers() async {
    final raw = (await SharedPreferences.getInstance()).getString(_membersKey);
    if (raw == null) return const [];
    return [
      for (final item in jsonDecode(raw) as List)
        SafetyProfile.fromJson(item as Map<String, Object?>),
    ];
  }

  @override
  Future<void> saveMember(SafetyProfile profile) async {
    final members = [
      for (final item in await loadMembers())
        if (item.id != profile.id) item,
      profile,
    ];
    await _writeMembers(members);
  }

  @override
  Future<void> deleteMember(String id) async => _writeMembers([
    for (final item in await loadMembers())
      if (item.id != id) item,
  ]);

  Future<void> _writeMembers(List<SafetyProfile> members) async {
    await (await SharedPreferences.getInstance()).setString(
      _membersKey,
      jsonEncode([for (final item in members) item.toJson()]),
    );
  }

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

class RemoteProfileRepository implements ProfileRepository {
  RemoteProfileRepository({required this.client});

  static const consentVersion = '2026-08';
  final BackendClient client;

  @override
  Future<SafetyProfile?> loadPrimaryProfile() async {
    final data = await client.request('GET', '/v1/profile');
    return data == null
        ? null
        : SafetyProfile.fromJson(data as Map<String, Object?>);
  }

  @override
  Future<void> savePrimaryProfile(SafetyProfile profile) async {
    await client.request('PUT', '/v1/profile', body: profile.toJson());
  }

  @override
  Future<void> deletePrimaryProfile() async {
    await client.request('DELETE', '/v1/profile');
  }

  @override
  Future<List<SafetyProfile>> loadMembers() async {
    final data = await client.request('GET', '/v1/profiles');
    return [
      for (final item in (data as List?) ?? const [])
        if (SafetyProfile.fromJson(item as Map<String, Object?>)
            case final profile when profile.id != 'primary')
          profile,
    ];
  }

  @override
  Future<void> saveMember(SafetyProfile profile) async {
    await client.request(
      'PUT',
      '/v1/profiles/${Uri.encodeComponent(profile.id)}',
      body: profile.toJson(),
    );
  }

  @override
  Future<void> deleteMember(String id) async {
    await client.request('DELETE', '/v1/profiles/${Uri.encodeComponent(id)}');
  }

  @override
  Future<ConsentRecord?> loadConsent() async {
    final data = await client.request('GET', '/v1/consents/$consentVersion');
    return data == null
        ? null
        : ConsentRecord.fromJson(data as Map<String, Object?>);
  }

  @override
  Future<void> saveConsent(ConsentRecord consent) async {
    await client.request(
      'PUT',
      '/v1/consents/${Uri.encodeComponent(consent.version)}',
      body: consent.toJson(),
    );
  }
}
