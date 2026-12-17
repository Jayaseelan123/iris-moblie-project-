import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists Civil Site Checks learning progress on-device using SharedPreferences
/// (same pattern as Construction Learning; no dedicated backend progress API exists).
class CivilSiteChecksProgressStore {
  CivilSiteChecksProgressStore._();

  static const _kStateKey = 'iris_civil_site_checks_progress_v1';

  static Future<Map<String, dynamic>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStateKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return {};
  }

  static Future<void> save(Map<String, dynamic> state) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kStateKey, jsonEncode(state));
    } catch (_) {}
  }

  static Future<CivilLessonProgress> lesson(String lessonId) async {
    final all = await load();
    final raw = all[lessonId];
    if (raw is Map) {
      return CivilLessonProgress.fromJson(Map<String, dynamic>.from(raw));
    }
    return CivilLessonProgress.empty(lessonId);
  }

  static Future<void> upsert(
    String lessonId,
    CivilLessonProgress progress,
  ) async {
    final all = await load();
    all[lessonId] = progress.toJson();
    await save(all);
  }
}

enum CivilLearningStatus { notStarted, inProgress, completed }

class CivilLessonProgress {
  CivilLessonProgress({
    required this.lessonId,
    required this.status,
    required this.sectionIndex,
    required this.reviewedChecklistIds,
    required this.quizSelections,
    required this.quizSubmitted,
    required this.quizScore,
    required this.updatedAtIso,
  });

  factory CivilLessonProgress.empty(String lessonId) => CivilLessonProgress(
        lessonId: lessonId,
        status: CivilLearningStatus.notStarted,
        sectionIndex: 0,
        reviewedChecklistIds: {},
        quizSelections: {},
        quizSubmitted: false,
        quizScore: 0,
        updatedAtIso: DateTime.now().toUtc().toIso8601String(),
      );

  factory CivilLessonProgress.fromJson(Map<String, dynamic> json) {
    final statusRaw = '${json['status'] ?? 'notStarted'}';
    final status = CivilLearningStatus.values.firstWhere(
      (e) => e.name == statusRaw,
      orElse: () => CivilLearningStatus.notStarted,
    );
    final reviewed = <String>{};
    final rawReviewed = json['reviewedChecklistIds'];
    if (rawReviewed is List) {
      for (final id in rawReviewed) {
        if (id != null && '$id'.isNotEmpty) reviewed.add('$id');
      }
    }
    final selections = <int, int>{};
    final rawSel = json['quizSelections'];
    if (rawSel is Map) {
      for (final e in rawSel.entries) {
        final k = int.tryParse('${e.key}');
        final v = int.tryParse('${e.value}');
        if (k != null && v != null) selections[k] = v;
      }
    }
    return CivilLessonProgress(
      lessonId: '${json['lessonId'] ?? ''}',
      status: status,
      sectionIndex: int.tryParse('${json['sectionIndex']}') ?? 0,
      reviewedChecklistIds: reviewed,
      quizSelections: selections,
      quizSubmitted: json['quizSubmitted'] == true,
      quizScore: int.tryParse('${json['quizScore']}') ?? 0,
      updatedAtIso:
          '${json['updatedAtIso'] ?? DateTime.now().toUtc().toIso8601String()}',
    );
  }

  final String lessonId;
  final CivilLearningStatus status;
  final int sectionIndex;
  final Set<String> reviewedChecklistIds;
  final Map<int, int> quizSelections;
  final bool quizSubmitted;
  final int quizScore;
  final String updatedAtIso;

  Map<String, dynamic> toJson() => {
        'lessonId': lessonId,
        'status': status.name,
        'sectionIndex': sectionIndex,
        'reviewedChecklistIds': reviewedChecklistIds.toList(),
        'quizSelections': {
          for (final e in quizSelections.entries) '${e.key}': e.value,
        },
        'quizSubmitted': quizSubmitted,
        'quizScore': quizScore,
        'updatedAtIso': updatedAtIso,
      };

  CivilLessonProgress copyWith({
    CivilLearningStatus? status,
    int? sectionIndex,
    Set<String>? reviewedChecklistIds,
    Map<int, int>? quizSelections,
    bool? quizSubmitted,
    int? quizScore,
  }) {
    return CivilLessonProgress(
      lessonId: lessonId,
      status: status ?? this.status,
      sectionIndex: sectionIndex ?? this.sectionIndex,
      reviewedChecklistIds:
          reviewedChecklistIds ?? this.reviewedChecklistIds,
      quizSelections: quizSelections ?? this.quizSelections,
      quizSubmitted: quizSubmitted ?? this.quizSubmitted,
      quizScore: quizScore ?? this.quizScore,
      updatedAtIso: DateTime.now().toUtc().toIso8601String(),
    );
  }
}
