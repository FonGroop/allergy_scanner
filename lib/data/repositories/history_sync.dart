import '../../domain/models/allergy_models.dart';
import '../services/backend_client.dart';
import 'device_scan_store.dart';

/// Keeps the scan history of every phone signed in to an account the same.
///
/// Scans evaluated on this phone are saved here first and uploaded when the
/// server can be reached; deletions are repeated on the server the same way.
/// Everything not yet confirmed waits in the device store's outbox, so a scan
/// made offline is sent on a later attempt, even after a restart.
class HistorySync {
  HistorySync({required this.device, required this.client});

  final DeviceScanStore device;
  final BackendClient client;

  /// The server returns at most this many of the newest scans.
  static const pageSize = 200;

  /// Scans per upload request, which keeps each request small.
  static const batchSize = 20;

  /// Sends what this phone still owes the server. Stops at the first failure;
  /// the rest stays queued for the next attempt.
  Future<void> push(String uid) async {
    final pending = await device.pendingUploads(uid);
    for (var start = 0; start < pending.length; start += batchSize) {
      final batch = pending.sublist(
        start,
        (start + batchSize).clamp(0, pending.length),
      );
      await client.request(
        'POST',
        '/v1/scans/device',
        body: {
          'results': [for (final result in batch) result.toJson()],
        },
      );
      await device.confirmUploaded(uid, batch);
    }
    for (final id in (await device.loadOutbox(uid)).deletes) {
      await client.request('DELETE', '/v1/scans/${Uri.encodeComponent(id)}');
      await device.confirmDeleted(uid, id);
    }
  }

  /// The account's history, or null when it has not changed since [etag].
  /// A new list is saved for offline use, and this phone's scans deleted on
  /// another device are removed here too.
  Future<({ServerHistory server, List<ScanResult> device})?> pull(
    String uid, {
    String? etag,
  }) async {
    final response = await client.exchange(
      'GET',
      '/v1/scans',
      headers: {'If-None-Match': ?etag},
    );
    if (response.statusCode == 304) return null;
    final data = BackendClient.decode(response) as List<Object?>;
    final server = ServerHistory([
      for (final item in data)
        ScanResult.fromJson(item as Map<String, Object?>),
    ], response.headers['etag']);
    final kept = await device.applyServerHistory(
      uid,
      server,
      complete: server.scans.length < pageSize,
    );
    return (server: server, device: kept);
  }

  /// Deletes the account's whole history on the server, then on this phone.
  Future<void> deleteAll() async {
    await client.request('DELETE', '/v1/scans');
    await device.deleteAllScans();
  }
}
