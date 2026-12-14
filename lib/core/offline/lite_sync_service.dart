import 'dart:io';
import 'dart:typed_data';

import '../api/lite_api.dart';
import '../errors/app_failure.dart';
import '../network/network_monitor.dart';
import '../services/api_service.dart';
import '../utilities/app_logger.dart';
import 'lite_offline_models.dart';
import 'lite_offline_store.dart';

/// Flushes the Lite outbox when connectivity returns.
/// Never bypasses backend authorization — every item is re-submitted to APIs.
class LiteSyncService {
  LiteSyncService({
    LiteApi? api,
    NetworkMonitor? monitor,
    LiteOfflineStore? store,
  })  : _api = api ?? LiteApi(),
        _monitor = monitor ?? NetworkMonitor(),
        _store = store ?? LiteOfflineStore.instance;

  final LiteApi _api;
  final NetworkMonitor _monitor;
  final LiteOfflineStore _store;

  bool _flushing = false;

  Future<bool> get isOnline => _monitor.checkOnline();

  Stream<bool> get onOnlineChanged => _monitor.onOnlineChanged;

  Future<void> start() async {
    onOnlineChanged.listen((online) {
      if (online) {
        flush();
      }
    });
    if (await isOnline) {
      await flush();
    }
  }

  Future<List<LiteOutboxEntry>> pendingEntries() => _store.readOutbox();

  Future<void> flush() async {
    if (_flushing) return;
    if (!await isOnline) return;
    _flushing = true;
    try {
      final entries = await _store.readOutbox();
      for (final entry in entries) {
        if (entry.status == LiteOutboxStatus.completed) continue;
        if (entry.status == LiteOutboxStatus.conflict) continue;
        await _flushOne(entry);
      }
      await _store.removeCompleted();
    } finally {
      _flushing = false;
    }
  }

  Future<void> _flushOne(LiteOutboxEntry entry) async {
    entry.status = LiteOutboxStatus.syncing;
    entry.attempts += 1;
    await _store.updateEntry(entry);

    try {
      // Conflict safety: if server has newer data for headcount/cement, stop.
      if (entry.kind == LiteOutboxKind.headcount ||
          entry.kind == LiteOutboxKind.cement) {
        final conflict = await _hasNewerServerData(entry);
        if (conflict) {
          entry.status = LiteOutboxStatus.conflict;
          entry.lastError =
              'Server has newer data. Review online before overwriting.';
          await _store.updateEntry(entry);
          return;
        }
      }

      if (entry.kind == LiteOutboxKind.photo) {
        await _flushPhoto(entry);
      } else {
        await _api.sendIdempotent(
          entry.method,
          entry.endpoint,
          entry.body,
          clientEventId: entry.clientEventId,
        );
      }
      entry.status = LiteOutboxStatus.completed;
      entry.lastError = null;
      await _store.updateEntry(entry);
    } on AppFailure catch (f) {
      AppLogger.warn(
        'LiteSync',
        'Outbox ${entry.kind.name} failed (${f.statusCode} ${f.code})',
      );
      if (f.statusCode == 401 || f.statusCode == 403) {
        entry.status = LiteOutboxStatus.failed;
        entry.lastError = f.message;
      } else if (f.statusCode == 409) {
        entry.status = LiteOutboxStatus.conflict;
        entry.lastError = f.message;
      } else if (f.statusCode == 422 || f.statusCode == 400) {
        entry.status = LiteOutboxStatus.failed;
        entry.lastError = f.message;
      } else {
        entry.status = LiteOutboxStatus.pending;
        entry.lastError = f.message;
      }
      await _store.updateEntry(entry);
    } catch (e) {
      entry.status = LiteOutboxStatus.pending;
      entry.lastError = AppFailure.fromAny(e).message;
      await _store.updateEntry(entry);
    }
  }

  Future<void> _flushPhoto(LiteOutboxEntry entry) async {
    final siteId = '${entry.body['siteId'] ?? ''}';
    final path = '${entry.body['filePath'] ?? ''}';
    if (siteId.isEmpty || path.isEmpty) {
      throw const ValidationFailure('Queued photo is missing site or file path.');
    }
    final file = File(path);
    if (!await file.exists()) {
      throw const ValidationFailure('Queued photo file is no longer available.');
    }
    final bytes = await file.readAsBytes();
    final uploaded = await ApiService().uploadSiteMaterialAttachment(
      siteId,
      fileName: '${entry.body['fileName'] ?? 'lite_photo.jpg'}',
      bytes: Uint8List.fromList(bytes),
      projectId: entry.body['projectId']?.toString(),
      category: '${entry.body['category'] ?? 'work_progress'}',
      title: '${entry.body['title'] ?? 'Daily site photo'}',
      caption: entry.body['caption']?.toString(),
      latitude: double.tryParse('${entry.body['latitude'] ?? ''}'),
      longitude: double.tryParse('${entry.body['longitude'] ?? ''}'),
      capturedAt: DateTime.tryParse('${entry.body['capturedAt'] ?? ''}'),
      clientEventId: entry.clientEventId,
    );
    if (uploaded == null) {
      throw ValidationFailure(
        ApiService().lastMutationError ?? 'Photo sync failed.',
      );
    }
    try {
      await file.delete();
    } catch (_) {}
  }

  Future<bool> _hasNewerServerData(LiteOutboxEntry entry) async {
    final siteId = '${entry.body['siteId'] ?? entry.body['site_id'] ?? ''}';
    if (siteId.isEmpty) return false;
    final localAt = entry.localUpdatedAt;
    if (localAt == null) return false;
    try {
      final Map<String, dynamic> remote;
      if (entry.kind == LiteOutboxKind.headcount) {
        remote = await _api.dailyHeadcount(siteId);
      } else {
        remote = await _api.cementRegister(siteId);
      }
      final remoteRaw =
          '${remote['updated_at'] ?? remote['updatedAt'] ?? remote['saved_at'] ?? ''}';
      final remoteAt = DateTime.tryParse(remoteRaw);
      if (remoteAt == null) return false;
      entry.serverUpdatedAt = remoteAt.toUtc();
      return remoteAt.toUtc().isAfter(localAt.toUtc());
    } catch (_) {
      // If we cannot read, allow retry — backend remains source of truth on write.
      return false;
    }
  }
}
