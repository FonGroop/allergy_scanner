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

/// What this phone still has to send to the server: scans to upload and
/// deletions to repeat there. Kept until the server confirms each one.
class HistoryOutbox {
  const HistoryOutbox({this.uploads = const {}, this.deletes = const {}});

  final Set<String> uploads;
  final Set<String> deletes;

  bool get isEmpty => uploads.isEmpty && deletes.isEmpty;
}

/// The account's history as the server last returned it, for offline use.
class ServerHistory {
  const ServerHistory(this.scans, this.etag);

  final List<ScanResult> scans;

  /// The server's version of this list, for asking whether it changed.
  final String? etag;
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

  Future<HistoryOutbox> _outbox(String scope) async {
    final raw = await _read(scope, 'outbox') as Map<String, Object?>?;
    if (raw == null) {
      // Scans saved before history sync existed are uploaded once.
      return HistoryOutbox(
        uploads: {for (final result in await _history(scope)) result.id},
      );
    }
    return HistoryOutbox(
      uploads: {...(raw['uploads'] as List).cast<String>()},
      deletes: {...(raw['deletes'] as List).cast<String>()},
    );
  }

  Future<void> _writeOutbox(String uid, String scope, HistoryOutbox outbox) =>
      _write(uid, scope, 'outbox', {
        'uploads': outbox.uploads.toList(),
        'deletes': outbox.deletes.toList(),
      });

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

  // The outbox is written first: an upload whose scan was never saved is
  // dropped, while a saved scan missing from the outbox would never upload.
  Future<void> saveFor(String uid, ScanResult result) => _serialize(() async {
    verifyUid(uid);
    final scope = await _scope(uid);
    final outbox = await _outbox(scope);
    await _writeOutbox(
      uid,
      scope,
      HistoryOutbox(
        uploads: {...outbox.uploads, result.id},
        deletes: {...outbox.deletes}..remove(result.id),
      ),
    );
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
        final outbox = await _outbox(scope);
        await _writeOutbox(
          uid,
          scope,
          HistoryOutbox(
            uploads: {...outbox.uploads, result.id},
            deletes: outbox.deletes,
          ),
        );
        history[index] = result;
        await _write(uid, scope, 'history', history);
        return true;
      });

  /// Removes a scan from this phone, if it is here, and queues its deletion
  /// on the server, where any of the account's devices may have put it.
  @override
  Future<void> deleteScan(String scanId) {
    final uid = requireUid();
    return _serialize(() async {
      final scope = await _scope(uid);
      final outbox = await _outbox(scope);
      await _writeOutbox(
        uid,
        scope,
        HistoryOutbox(
          uploads: {...outbox.uploads}..remove(scanId),
          deletes: {...outbox.deletes, scanId},
        ),
      );
      await _write(uid, scope, 'history', [
        for (final result in await _history(scope))
          if (result.id != scanId) result.toJson(),
      ]);
    });
  }

  /// Clears this phone's copy after the server's history was deleted.
  @override
  Future<void> deleteAllScans() {
    final uid = requireUid();
    return _serialize(() async {
      final scope = await _scope(uid);
      await _writeOutbox(uid, scope, const HistoryOutbox());
      for (final kind in ['history', 'server-history']) {
        final file = await _file(scope, kind);
        verifyUid(uid);
        if (await file.exists()) await file.delete();
      }
    });
  }

  Future<HistoryOutbox> loadOutbox(String uid) => _serialize(() async {
    verifyUid(uid);
    return _outbox(await _scope(uid));
  });

  /// The saved scans still waiting for upload, oldest first.
  Future<List<ScanResult>> pendingUploads(String uid) => _serialize(() async {
    verifyUid(uid);
    final scope = await _scope(uid);
    final outbox = await _outbox(scope);
    final history = await _history(scope);
    final pending = [
      for (final result in history.reversed)
        if (outbox.uploads.contains(result.id)) result,
    ];
    if (pending.length != outbox.uploads.length) {
      // Deleted or expired before they were sent.
      await _writeOutbox(
        uid,
        scope,
        HistoryOutbox(
          uploads: {for (final result in pending) result.id},
          deletes: outbox.deletes,
        ),
      );
    }
    return pending;
  });

  /// Marks scans as on the server, unless one changed while it was sent.
  Future<void> confirmUploaded(String uid, List<ScanResult> sent) => _serialize(
    () async {
      verifyUid(uid);
      final scope = await _scope(uid);
      final outbox = await _outbox(scope);
      final current = {
        for (final result in await _history(scope)) result.id: result,
      };
      await _writeOutbox(
        uid,
        scope,
        HistoryOutbox(
          uploads: {
            for (final id in outbox.uploads)
              if (!sent.any((item) => item.id == id && current[id] == item)) id,
          },
          deletes: outbox.deletes,
        ),
      );
    },
  );

  Future<void> confirmDeleted(String uid, String scanId) =>
      _serialize(() async {
        verifyUid(uid);
        final scope = await _scope(uid);
        final outbox = await _outbox(scope);
        await _writeOutbox(
          uid,
          scope,
          HistoryOutbox(
            uploads: outbox.uploads,
            deletes: {...outbox.deletes}..remove(scanId),
          ),
        );
      });

  Future<ServerHistory?> loadServerHistory(String uid) => _serialize(() async {
    verifyUid(uid);
    final raw = await _read(await _scope(uid), 'server-history');
    verifyUid(uid);
    if (raw == null) return null;
    final data = raw as Map<String, Object?>;
    final now = DateTime.now().toUtc();
    return ServerHistory(
      [
        for (final item in data['scans'] as List)
          ScanResult.fromJson(item as Map<String, Object?>),
      ].where((result) => result.expiresAt.isAfter(now)).toList(),
      data['etag'] as String?,
    );
  });

  /// Keeps the server's list for offline use, and removes this phone's
  /// uploaded scans that are no longer on the server: deleted on another
  /// device. Returns this phone's remaining scans.
  ///
  /// [complete] says the list holds the whole history; otherwise only scans
  /// newer than its oldest entry can be known to be gone.
  Future<List<ScanResult>> applyServerHistory(
    String uid,
    ServerHistory server, {
    required bool complete,
  }) => _serialize(() async {
    verifyUid(uid);
    final scope = await _scope(uid);
    await _write(uid, scope, 'server-history', {
      'scans': [for (final result in server.scans) result.toJson()],
      'etag': server.etag,
    });
    final onServer = {for (final result in server.scans) result.id};
    final oldest = server.scans.isEmpty
        ? null
        : server.scans
              .map((result) => result.createdAt)
              .reduce((a, b) => a.isBefore(b) ? a : b);
    final outbox = await _outbox(scope);
    final history = await _history(scope);
    final kept = [
      for (final result in history)
        if (onServer.contains(result.id) ||
            outbox.uploads.contains(result.id) ||
            !(complete || (oldest != null && result.createdAt.isAfter(oldest))))
          result,
    ];
    if (kept.length != history.length) {
      await _write(uid, scope, 'history', [
        for (final result in kept) result.toJson(),
      ]);
    }
    return kept;
  });
}
