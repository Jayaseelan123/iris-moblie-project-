import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'guided_tour_models.dart';

/// Persists guided-tour progress per user + persona (SharedPreferences).
class GuidedTourPrefs {
  GuidedTourPrefs._();

  static const _kWelcomeSeen = 'iris_guided_tour_welcome_seen_v1';
  static const _kProgress = 'iris_guided_tour_progress_v1';

  static String _userScope(String? userId, String personaName) =>
      '${(userId ?? 'anon').trim()}_$personaName';

  static Future<bool> hasSeenWelcome({
    required String? userId,
    required String personaName,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _decodeMap(prefs.getString(_kWelcomeSeen));
      return map[_userScope(userId, personaName)] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setWelcomeSeen({
    required String? userId,
    required String personaName,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _decodeMap(prefs.getString(_kWelcomeSeen));
      map[_userScope(userId, personaName)] = true;
      await prefs.setString(_kWelcomeSeen, jsonEncode(map));
    } catch (_) {}
  }

  static Future<GuidedTourProgress> loadProgress({
    required String? userId,
    required String personaName,
    required String tourId,
    int version = 1,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final root = _decodeMap(prefs.getString(_kProgress));
      final scope = _userScope(userId, personaName);
      final scoped = root[scope];
      if (scoped is Map && scoped[tourId] is Map) {
        final p = GuidedTourProgress.fromJson(
          Map<String, dynamic>.from(scoped[tourId] as Map),
        );
        // New tour version → allow discovery without forcing full replay.
        if (p.version < version && p.completed) {
          return p.copyWith(version: version, completed: false, started: true);
        }
        return p;
      }
    } catch (_) {}
    return GuidedTourProgress.empty(tourId, version: version);
  }

  static Future<void> saveProgress({
    required String? userId,
    required String personaName,
    required GuidedTourProgress progress,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final root = _decodeMap(prefs.getString(_kProgress));
      final scope = _userScope(userId, personaName);
      final scoped = root[scope] is Map
          ? Map<String, dynamic>.from(root[scope] as Map)
          : <String, dynamic>{};
      scoped[progress.tourId] = progress
          .copyWith(updatedAtIso: DateTime.now().toUtc().toIso8601String())
          .toJson();
      root[scope] = scoped;
      await prefs.setString(_kProgress, jsonEncode(root));
    } catch (_) {}
  }

  static Map<String, dynamic> _decodeMap(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return {};
  }
}
