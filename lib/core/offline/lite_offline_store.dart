import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'lite_offline_models.dart';

/// Durable Lite cache + outbox. Cleared on sign-out / account switch.
class LiteOfflineStore {
  LiteOfflineStore._();
  static final LiteOfflineStore instance = LiteOfflineStore._();

  static const _outboxKey = 'lite_outbox_v1';
  static const _projectsKey = 'lite_cache_projects_v1';
  static const _sitesKey = 'lite_cache_sites_v1';
  static const _drawingsKey = 'lite_cache_drawings_v1';
  static const _headcountDraftKey = 'lite_draft_headcount_v1';
  static const _cementDraftKey = 'lite_draft_cement_v1';
  static const _ownerKey = 'lite_cache_owner_v1';

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  String newClientEventId() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> bindOwner(String userId, String organizationId) async {
    final prefs = await _prefs;
    final next = '$userId|$organizationId';
    final prev = prefs.getString(_ownerKey);
    if (prev != null && prev.isNotEmpty && prev != next) {
      await clearSensitive();
    }
    await prefs.setString(_ownerKey, next);
  }

  Future<void> clearSensitive() async {
    final prefs = await _prefs;
    await prefs.remove(_outboxKey);
    await prefs.remove(_projectsKey);
    await prefs.remove(_sitesKey);
    await prefs.remove(_drawingsKey);
    await prefs.remove(_headcountDraftKey);
    await prefs.remove(_cementDraftKey);
    await prefs.remove(_ownerKey);
  }

  Future<List<LiteOutboxEntry>> readOutbox() async {
    final prefs = await _prefs;
    return LiteOutboxEntry.decodeList(prefs.getString(_outboxKey));
  }

  Future<void> writeOutbox(List<LiteOutboxEntry> entries) async {
    final prefs = await _prefs;
    await prefs.setString(_outboxKey, LiteOutboxEntry.encodeList(entries));
  }

  Future<void> enqueue(LiteOutboxEntry entry) async {
    final entries = await readOutbox();
    // Same clientEventId = same logical submission (no duplicates).
    final withoutDup = [
      for (final e in entries)
        if (e.clientEventId != entry.clientEventId && e.id != entry.id) e,
    ];
    withoutDup.add(entry);
    await writeOutbox(withoutDup);
  }

  Future<void> updateEntry(LiteOutboxEntry entry) async {
    final entries = await readOutbox();
    final next = [
      for (final e in entries)
        if (e.id == entry.id) entry else e,
    ];
    await writeOutbox(next);
  }

  Future<void> removeCompleted({Duration keepFor = const Duration(hours: 12)}) async {
    final cutoff = DateTime.now().toUtc().subtract(keepFor);
    final entries = await readOutbox();
    await writeOutbox([
      for (final e in entries)
        if (e.status != LiteOutboxStatus.completed ||
            e.createdAt.isAfter(cutoff))
          e,
    ]);
  }

  Future<void> cacheProjects(List<Map<String, dynamic>> rows) async {
    final prefs = await _prefs;
    await prefs.setString(_projectsKey, jsonEncode(rows));
  }

  Future<List<Map<String, dynamic>>> cachedProjects() async {
    final prefs = await _prefs;
    return _decodeMaps(prefs.getString(_projectsKey));
  }

  Future<void> cacheSites(List<Map<String, dynamic>> rows) async {
    final prefs = await _prefs;
    await prefs.setString(_sitesKey, jsonEncode(rows));
  }

  Future<List<Map<String, dynamic>>> cachedSites() async {
    final prefs = await _prefs;
    return _decodeMaps(prefs.getString(_sitesKey));
  }

  Future<void> cacheDrawings(List<Map<String, dynamic>> rows) async {
    final prefs = await _prefs;
    await prefs.setString(_drawingsKey, jsonEncode(rows));
  }

  Future<List<Map<String, dynamic>>> cachedDrawings() async {
    final prefs = await _prefs;
    return _decodeMaps(prefs.getString(_drawingsKey));
  }

  Future<void> saveHeadcountDraft(String siteId, Map<String, dynamic> draft) async {
    final prefs = await _prefs;
    final all = Map<String, dynamic>.from(
      jsonDecode(prefs.getString(_headcountDraftKey) ?? '{}') as Map? ?? {},
    );
    all[siteId] = draft;
    await prefs.setString(_headcountDraftKey, jsonEncode(all));
  }

  Future<Map<String, dynamic>?> headcountDraft(String siteId) async {
    final prefs = await _prefs;
    final all = jsonDecode(prefs.getString(_headcountDraftKey) ?? '{}');
    if (all is! Map) return null;
    final row = all[siteId];
    if (row is Map) return Map<String, dynamic>.from(row);
    return null;
  }

  Future<void> saveCementDraft(String siteId, Map<String, dynamic> draft) async {
    final prefs = await _prefs;
    final all = Map<String, dynamic>.from(
      jsonDecode(prefs.getString(_cementDraftKey) ?? '{}') as Map? ?? {},
    );
    all[siteId] = draft;
    await prefs.setString(_cementDraftKey, jsonEncode(all));
  }

  Future<Map<String, dynamic>?> cementDraft(String siteId) async {
    final prefs = await _prefs;
    final all = jsonDecode(prefs.getString(_cementDraftKey) ?? '{}');
    if (all is! Map) return null;
    final row = all[siteId];
    if (row is Map) return Map<String, dynamic>.from(row);
    return null;
  }

  static List<Map<String, dynamic>> _decodeMaps(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final row in decoded)
          if (row is Map) Map<String, dynamic>.from(row),
      ];
    } catch (_) {
      return const [];
    }
  }
}
