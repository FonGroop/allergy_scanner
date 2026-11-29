import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/models/allergy_models.dart';
import '../../domain/models/scan_failure.dart';
import '../../domain/repositories/repositories.dart';

class SavedScanSetup {
  const SavedScanSetup(
    this.profile,
    this.consent,
    this.savedAt, {
    this.members = const [],
  });

  final SafetyProfile profile;

  /// Household members besides the account owner, for offline scans.
  final List<SafetyProfile> members;
  final ConsentRecord consent;
  final DateTime savedAt;

  static const consentVersion = '2026-08';

  bool get isValid =>
      profile.id == 'primary' &&
      consent.version == consentVersion &&
      consent.adultConfirmed &&
      consent.healthDataConsent;
}

/// The hosted app's device data. The server and Firebase UID both form part
/// of the account scope. Only the encryption key is kept in platform storage.
class DeviceScanStore implements ScanResultStore {
  DeviceScanStore({
    required this.identity,
    required String server,
    this.directory = getApplicationSupportDirectory,
    this.keyStore = const FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  }) : _server = server.replaceAll(RegExp(r'/+$'), '');

  final AccountIdentity identity;
  final String _server;
  final Future<Directory> Function() directory;
  final FlutterSecureStorage keyStore;
  final _cipher = AesGcm.with256bits();
  Future<void> _tail = Future.value();

  String requireUid() =>
      identity.currentUid ??
      (throw const ScanFailure(ScanFailureKind.authenticationFailed));

  void verifyUid(String uid) {
    if (uid != identity.currentUid) {
      throw const ScanFailure(ScanFailureKind.authenticationFailed);
    }
  }

  Future<T> _serialize<T>(Future<T> Function() work) {
    final pending = _tail.then((_) => work());
    _tail = pending.then((_) {}, onError: (Object _, StackTrace _) {});
    return pending;
  }

  Future<String> _scope(String uid) async {
    final hash = await Sha256().hash(utf8.encode(jsonEncode([_server, uid])));
    return base64Url.encode(hash.bytes);
  }

  Future<File> _file(String scope, String kind) async {
    final base = await directory();
    return File('${base.path}/offline-labels-v1/$scope/$kind');
  }

  String _keyName(String scope) => 'offline-labels-v1:$scope';

  Future<SecretKey> _key(String scope, {required bool create}) async {
    final encoded = await keyStore.read(key: _keyName(scope));
    if (encoded != null) return SecretKey(base64Decode(encoded));
    if (!create) throw const FormatException('Missing device data key');
    final key = await _cipher.newSecretKey();
    await keyStore.write(
      key: _keyName(scope),
      value: base64Encode(await key.extractBytes()),
    );
    return key;
  }

  Future<Object?> _read(String scope, String kind) async {
    final file = await _file(scope, kind);
    if (!await file.exists()) return null;
    final box = SecretBox.fromConcatenation(
      await file.readAsBytes(),
      nonceLength: _cipher.nonceLength,
      macLength: _cipher.macAlgorithm.macLength,
    );
    final clear = await _cipher.decrypt(
      box,
      secretKey: await _key(scope, create: false),
      aad: utf8.encode('$scope/$kind'),
    );
    return jsonDecode(utf8.decode(clear));
  }

  Future<void> _write(
    String uid,
    String scope,
    String kind,
    Object data,
  ) async {
    verifyUid(uid);
    final file = await _file(scope, kind);
    final box = await _cipher.encrypt(
      utf8.encode(jsonEncode(data)),
      secretKey: await _key(scope, create: true),
      aad: utf8.encode('$scope/$kind'),
    );
    await file.parent.create(recursive: true);
    final pending = File('${file.path}.tmp');
    try {
      await pending.writeAsBytes(box.concatenation(), flush: true);
      verifyUid(uid);
      await pending.rename(file.path);
    } finally {
      if (await pending.exists()) await pending.delete();
    }
  }

  Future<SavedScanSetup?> loadSetup(String uid) => _serialize(() async {
    verifyUid(uid);
    final raw = await _read(await _scope(uid), 'setup');
    verifyUid(uid);
    if (raw == null) return null;
    final data = raw as Map<String, Object?>;
    final setup = SavedScanSetup(
      SafetyProfile.fromJson(data['profile'] as Map<String, Object?>),
      ConsentRecord.fromJson(data['consent'] as Map<String, Object?>),
      DateTime.parse(data['savedAt'] as String),
      members: [
        for (final item in (data['members'] as List?) ?? const [])
          SafetyProfile.fromJson(item as Map<String, Object?>),
      ],
    );
    return setup.isValid ? setup : null;
  });

  Future<void> saveSetup(String uid, SavedScanSetup setup) =>
      _serialize(() async {
        if (!setup.isValid) throw ArgumentError('Invalid offline setup');
        await _write(uid, await _scope(uid), 'setup', {
          'profile': setup.profile.toJson(),
          'consent': setup.consent.toJson(),
          'savedAt': setup.savedAt.toIso8601String(),
          'members': [for (final item in setup.members) item.toJson()],
        });
      });

  Future<void> clearSetup(String uid) => _serialize(() async {
    final file = await _file(await _scope(uid), 'setup');
    if (await file.exists()) await file.delete();
  });

  Future<void> clearAccount(String uid) => _serialize(() async {
    final scope = await _scope(uid);
    final folder = (await _file(scope, 'setup')).parent;
    // Erase the key first so even an interrupted deletion leaves no readable data.
    await keyStore.delete(key: _keyName(scope));
    if (await folder.exists()) await folder.delete(recursive: true);
  });

  Future<List<ScanResult>> _history(String scope, {String? pruneForUid}) async {
    final raw = (await _read(scope, 'history') as List?) ?? const [];
    final now = DateTime.now().toUtc();
    final history =
        raw
            .cast<Map<String, Object?>>()
            .map(ScanResult.fromJson)
            .where((result) => result.expiresAt.isAfter(now))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (pruneForUid != null && raw.length != history.length) {
      await _write(pruneForUid, scope, 'history', history);
    }
    return history;
  }

  @override
  Future<List<ScanResult>> loadHistory() {
    final uid = requireUid();
    return _serialize(() async {
      final scope = await _scope(uid);
      final history = await _history(scope, pruneForUid: uid);
      verifyUid(uid);
      return history;
    });
  }

  @override
  Future<void> saveResult(ScanResult result) => saveFor(requireUid(), result);

  Future<void> saveFor(String uid, ScanResult result) => _serialize(() async {
    verifyUid(uid);
    final scope = await _scope(uid);
    final history = await _history(scope);
    await _write(uid, scope, 'history', [
      result.toJson(),
      for (final item in history)
        if (item.id != result.id) item.toJson(),
    ]);
  });

  /// A correction arriving after the user deleted the scan cannot restore it.
  Future<bool> updateResult(String uid, ScanResult result) =>
      _serialize(() async {
        verifyUid(uid);
        final scope = await _scope(uid);
        final history = await _history(scope);
        final index = history.indexWhere((item) => item.id == result.id);
        if (index < 0) return false;
        history[index] = result;
        await _write(uid, scope, 'history', history);
        return true;
      });

  @override
  Future<void> deleteScan(String scanId) {
    final uid = requireUid();
    return _serialize(() async {
      final scope = await _scope(uid);
      await _write(uid, scope, 'history', [
        for (final result in await _history(scope))
          if (result.id != scanId) result.toJson(),
      ]);
    });
  }

  @override
  Future<void> deleteAllScans() {
    final uid = requireUid();
    return _serialize(() async {
      final file = await _file(await _scope(uid), 'history');
      verifyUid(uid);
      if (await file.exists()) await file.delete();
    });
  }
}
