import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/auth/rbac_permissions.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/providers/app_state.dart';
import '../lite_persona.dart';

/// Supported report workflows in the IRIS Reporting System.
enum ReportingType {
  weekly('weekly', 'Weekly Report', '7-day Mon–Sun site report'),
  fourteenDay(
    'fourteen_day',
    '14 Days Report',
    'Continuous 14-calendar-day report',
  ),
  monthly('monthly', 'Monthly Report', 'Full calendar-month report'),
  enterprise(
    'enterprise',
    'Enterprise Report',
    'Consolidated organization report',
  );

  const ReportingType(this.key, this.label, this.subtitle);

  final String key;
  final String label;
  final String subtitle;

  static ReportingType fromReport(Map<String, dynamic> report) {
    final sections = report['sections'];
    final raw =
        '${report['report_type'] ?? report['reportType'] ?? report['period_type'] ?? (sections is Map ? sections['reportType'] : null) ?? 'weekly'}'
            .toLowerCase()
            .trim();
    return switch (raw) {
      '14_day' ||
      '14_days' ||
      'fourteen_day' ||
      'fortnightly' => ReportingType.fourteenDay,
      'monthly' => ReportingType.monthly,
      'enterprise' => ReportingType.enterprise,
      _ => ReportingType.weekly,
    };
  }
}

/// Date boundary utilities following IRIS reporting conventions.
class ReportingDateUtils {
  ReportingDateUtils._();

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String isoDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Weekly boundary: Monday to Sunday (7 calendar days).
  static DateTimeRange weeklyRangeFor(DateTime anchor) {
    final day = dateOnly(anchor);
    final monday = day.subtract(Duration(days: day.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    return DateTimeRange(start: monday, end: sunday);
  }

  /// 14-day boundary: exact 14 consecutive calendar days (start .. start + 13).
  static DateTimeRange fourteenDayRangeFrom(DateTime start) {
    final s = dateOnly(start);
    final e = s.add(const Duration(days: 13));
    return DateTimeRange(start: s, end: e);
  }

  /// Validates that [start]..[end] covers strictly 14 inclusive calendar days.
  static bool isValidFourteenDayRange(DateTime start, DateTime end) {
    return inclusiveCalendarDays(start, end) == 14;
  }

  static int inclusiveCalendarDays(DateTime start, DateTime end) {
    final s = dateOnly(start);
    final e = dateOnly(end);
    return e.difference(s).inDays + 1;
  }

  /// Calendar month boundary handling 28/29/30/31-day months and leap years.
  static DateTimeRange monthlyRange(int year, int month) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0);
    return DateTimeRange(start: start, end: end);
  }

  static bool isLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);

  static ({int year, int month}) previousMonth(int year, int month) {
    if (month <= 1) return (year: year - 1, month: 12);
    return (year: year, month: month - 1);
  }

  static DateTime? tryParseDate(Object? raw) {
    if (raw == null) return null;
    if (raw is DateTime) return dateOnly(raw);
    final s = '$raw'.trim();
    if (s.isEmpty) return null;
    final parsed = DateTime.tryParse(s);
    if (parsed != null) return dateOnly(parsed);
    return null;
  }

  static bool isWithinRange(DateTime? d, DateTime start, DateTime end) {
    if (d == null) return false;
    final day = dateOnly(d);
    final s = dateOnly(start);
    final e = dateOnly(end);
    return !day.isBefore(s) && !day.isAfter(e);
  }
}

/// Counts of reports by backend status.
class ReportStatusSummary {
  const ReportStatusSummary({
    required this.total,
    required this.draft,
    required this.submitted,
    required this.pendingReview,
    required this.acknowledged,
    required this.rejected,
  });

  final int total;
  final int draft;
  final int submitted;
  final int pendingReview;
  final int acknowledged;
  final int rejected;

  factory ReportStatusSummary.fromReports(List<Map<String, dynamic>> reports) {
    var draft = 0;
    var submitted = 0;
    var pending = 0;
    var acknowledged = 0;
    var rejected = 0;
    for (final r in reports) {
      final s = '${r['status'] ?? 'draft'}'.toLowerCase().trim();
      if (s == 'draft' || s == '—' || s.isEmpty) {
        draft++;
      } else if (s == 'submitted') {
        submitted++;
      } else if (s == 'pending' || s == 'pending_review' || s == 'in_review') {
        pending++;
      } else if (s == 'acknowledged' || s == 'approved') {
        acknowledged++;
      } else if (s == 'rejected') {
        rejected++;
      }
    }
    return ReportStatusSummary(
      total: reports.length,
      draft: draft,
      submitted: submitted,
      pendingReview: pending,
      acknowledged: acknowledged,
      rejected: rejected,
    );
  }
}

/// Historical month-over-month comparison (null when previous period has no records).
class MonthlyComparisonData {
  const MonthlyComparisonData({
    required this.previousLabel,
    required this.currentLabel,
    required this.previousReportsCount,
    required this.currentReportsCount,
    required this.previousCompletedActivities,
    required this.currentCompletedActivities,
    required this.previousCementUsed,
    required this.currentCementUsed,
    required this.previousIssuesCount,
    required this.currentIssuesCount,
    required this.previousInspectionsCount,
    required this.currentInspectionsCount,
  });

  final String previousLabel;
  final String currentLabel;
  final int previousReportsCount;
  final int currentReportsCount;
  final int previousCompletedActivities;
  final int currentCompletedActivities;
  final double previousCementUsed;
  final double currentCementUsed;
  final int previousIssuesCount;
  final int currentIssuesCount;
  final int previousInspectionsCount;
  final int currentInspectionsCount;
}

/// Aggregated backend data for a 14-day, monthly, or enterprise report.
class AggregatedReportData {
  const AggregatedReportData({
    required this.startDate,
    required this.endDate,
    required this.calendarDays,
    required this.workingDaysRepresented,
    required this.dailySummaries,
    required this.completedActivities,
    required this.pendingActivities,
    required this.plannedProgressPct,
    required this.actualProgressPct,
    required this.cementOpening,
    required this.cementReceived,
    required this.cementUsed,
    required this.cementClosing,
    required this.materialsCount,
    required this.materialNames,
    required this.tradeManDays,
    required this.totalManDays,
    required this.photoCount,
    required this.documentsCount,
    required this.qualityTotal,
    required this.qualityPassed,
    required this.qualityFailed,
    required this.safetyObservations,
    required this.openIssues,
    required this.resolvedIssues,
    required this.pendingApprovalsCount,
    required this.comparison,
    this.errors = const [],
  });

  final DateTime startDate;
  final DateTime endDate;
  final int calendarDays;
  final int workingDaysRepresented;
  final Map<String, String> dailySummaries;
  final List<String> completedActivities;
  final List<String> pendingActivities;
  final double plannedProgressPct;
  final double actualProgressPct;
  final double cementOpening;
  final double cementReceived;
  final double cementUsed;
  final double cementClosing;
  final int materialsCount;
  final List<String> materialNames;
  final Map<String, int> tradeManDays;
  final int totalManDays;
  final int photoCount;
  final int documentsCount;
  final int qualityTotal;
  final int qualityPassed;
  final int qualityFailed;
  final int safetyObservations;
  final int openIssues;
  final int resolvedIssues;
  final int pendingApprovalsCount;
  final MonthlyComparisonData? comparison;
  final List<String> errors;
}

/// Permission helper aligned with IRIS RBAC and persona scopes.
class ReportingPermissions {
  const ReportingPermissions({
    required this.canViewReports,
    required this.canCreateOrEdit,
    required this.canSubmit,
    required this.canAcknowledge,
    required this.canExport,
    required this.canViewLabour,
    required this.canViewEnterprise,
    required this.canViewFinance,
  });

  final bool canViewReports;
  final bool canCreateOrEdit;
  final bool canSubmit;
  final bool canAcknowledge;
  final bool canExport;
  final bool canViewLabour;
  final bool canViewEnterprise;
  final bool canViewFinance;

  factory ReportingPermissions.resolve(AppState state, LitePersona persona) {
    final rbac = state.rbac;
    final hasExplicit = rbac.explicitPermissions.isNotEmpty;

    bool allow(String perm, bool personaFallback) {
      if (hasExplicit) return rbac.can(perm);
      return personaFallback;
    }

    final isAdmin = persona == LitePersona.organizationAdmin;
    final isPm = persona == LitePersona.projectManager;
    final isAccounts = persona == LitePersona.accountsManager;
    final isDesign = persona == LitePersona.designTeam;
    final isSite = persona == LitePersona.siteEngineer;

    return ReportingPermissions(
      canViewReports: allow(
        AppPermission.reportView,
        isAdmin || isPm || isAccounts || isSite || isDesign,
      ),
      canCreateOrEdit: allow(
        AppPermission.executionDailyReportCreate,
        isAdmin || isPm || isSite,
      ),
      canSubmit: allow(
        AppPermission.executionDailyReportCreate,
        isAdmin || isPm || isSite,
      ),
      canAcknowledge: allow(AppPermission.reportView, isAdmin || isAccounts),
      canExport: allow(
        AppPermission.reportExport,
        isAdmin || isPm || isAccounts,
      ),
      canViewLabour: allow(
        AppPermission.labourView,
        isAdmin || isPm || isSite || isAccounts,
      ),
      canViewEnterprise: isAdmin || isPm || isAccounts,
      canViewFinance:
          !isDesign &&
          allow(AppPermission.financeBudgetView, isAdmin || isAccounts),
    );
  }
}

/// Service that aggregates real backend data and manages persistent drafts + submissions.
class ReportingService {
  ReportingService({LiteApi? api}) : _api = api ?? LiteApi();

  final LiteApi _api;

  Future<AggregatedReportData> aggregatePeriod({
    required AppState state,
    required ReportingPermissions perms,
    required DateTime startDate,
    required DateTime endDate,
    String? projectId,
    String? siteId,
    bool includePreviousMonthComparison = false,
  }) async {
    final start = ReportingDateUtils.dateOnly(startDate);
    final end = ReportingDateUtils.dateOnly(endDate);
    final daysCount = ReportingDateUtils.inclusiveCalendarDays(start, end);
    final errors = <String>[];

    // Authorized project & site scope
    final authorizedProjectIds = {for (final p in state.projects) p.id};
    final targetProjectIds = projectId != null && projectId.isNotEmpty
        ? (authorizedProjectIds.contains(projectId) ? {projectId} : <String>{})
        : authorizedProjectIds;

    final authorizedSites = state.sites.where((s) {
      if (!targetProjectIds.contains(s.projectId)) return false;
      if (siteId != null && siteId.isNotEmpty) return s.id == siteId;
      return true;
    }).toList();
    final targetSiteIds = {for (final s in authorizedSites) s.id};
    final targetSiteNames = {for (final s in authorizedSites) s.name};

    final dailySummaries = <String, String>{};
    final workingDates = <String>{};
    var cementOpen = 0.0;
    var cementRec = 0.0;
    var cementUsed = 0.0;
    final tradeTotals = <String, int>{};
    var totalManDays = 0;
    var docsCount = 0;

    // Fetch backend daily logs, cement register & headcount for scoped sites
    for (final s in authorizedSites.take(6)) {
      for (var i = 0; i < daysCount; i++) {
        final d = ReportingDateUtils.isoDate(start.add(Duration(days: i)));
        try {
          final logRes = await _api.dailyLog(s.id, date: d);
          final items =
              logRes['items'] ?? logRes['logs'] ?? logRes['dailyLogs'];
          if (items is List && items.isNotEmpty) {
            workingDates.add(d);
            final lines = items
                .whereType<Map>()
                .map(
                  (m) => '${m['activity'] ?? m['summary'] ?? m['notes'] ?? ''}'
                      .trim(),
                )
                .where((t) => t.isNotEmpty)
                .join('; ');
            if (lines.isNotEmpty) {
              dailySummaries[d] = dailySummaries[d] == null
                  ? lines
                  : '${dailySummaries[d]} | $lines';
            }
          } else {
            final summary = '${logRes['summary'] ?? logRes['notes'] ?? ''}'
                .trim();
            if (summary.isNotEmpty) {
              workingDates.add(d);
              dailySummaries[d] = summary;
            }
          }
        } catch (e) {
          errors.add('Daily log (${s.name} $d): $e');
        }
      }

      try {
        final cemRes = await _api.cementRegister(s.id);
        final rows = cemRes['items'] ?? cemRes['entries'] ?? cemRes['register'];
        if (rows is List && rows.isNotEmpty) {
          for (final raw in rows.whereType<Map>()) {
            final d = ReportingDateUtils.tryParseDate(
              raw['date'] ?? raw['entry_date'] ?? raw['created_at'],
            );
            if (d == null || ReportingDateUtils.isWithinRange(d, start, end)) {
              cementOpen +=
                  double.tryParse(
                    '${raw['opening'] ?? raw['opening_balance'] ?? 0}',
                  ) ??
                  0;
              cementRec +=
                  double.tryParse(
                    '${raw['received'] ?? raw['received_qty'] ?? 0}',
                  ) ??
                  0;
              cementUsed +=
                  double.tryParse('${raw['used'] ?? raw['used_qty'] ?? 0}') ??
                  0;
            }
          }
        } else {
          cementOpen +=
              double.tryParse(
                '${cemRes['opening'] ?? cemRes['openingBags'] ?? cemRes['opening_bags'] ?? 0}',
              ) ??
              0;
          cementRec +=
              double.tryParse(
                '${cemRes['received'] ?? cemRes['receivedBags'] ?? cemRes['received_bags'] ?? 0}',
              ) ??
              0;
          cementUsed +=
              double.tryParse(
                '${cemRes['used'] ?? cemRes['issuedBags'] ?? cemRes['issued_bags'] ?? 0}',
              ) ??
              0;
        }
      } catch (e) {
        errors.add('Cement register (${s.name}): $e');
      }

      if (perms.canViewLabour) {
        try {
          final hcRes = await _api.dailyHeadcount(s.id);
          final rows = hcRes['items'] ?? hcRes['headcount'] ?? hcRes['trades'];
          if (rows is List) {
            for (final raw in rows.whereType<Map>()) {
              final d = ReportingDateUtils.tryParseDate(
                raw['date'] ?? raw['work_date'] ?? raw['created_at'],
              );
              if (d == null ||
                  ReportingDateUtils.isWithinRange(d, start, end)) {
                final trade = '${raw['trade'] ?? raw['role'] ?? 'General'}';
                final count =
                    (num.tryParse('${raw['headcount'] ?? raw['count'] ?? 0}') ??
                            0)
                        .round();
                tradeTotals[trade] = (tradeTotals[trade] ?? 0) + count;
                totalManDays += count;
              }
            }
          } else if (rows is Map) {
            for (final e in rows.entries) {
              final count = (num.tryParse('${e.value}') ?? 0).round();
              if (count > 0) {
                tradeTotals['${e.key}'] =
                    (tradeTotals['${e.key}'] ?? 0) + count;
                totalManDays += count;
              }
            }
          }
        } catch (e) {
          errors.add('Headcount (${s.name}): $e');
        }
      }
    }

    for (final pid in targetProjectIds.take(6)) {
      try {
        final docs = await _api.projectDocuments(pid);
        docsCount += docs.length;
      } catch (_) {}
    }

    // Aggregate AppState records within authorized scope & date range
    for (final dr in state.dailyReports) {
      final matchesSite =
          targetSiteIds.isEmpty ||
          targetSiteIds.contains(dr.siteId) ||
          targetSiteNames.contains(dr.siteName);
      if (!matchesSite) continue;
      final d = dr.reportDate;
      if (ReportingDateUtils.isWithinRange(d, start, end)) {
        final iso = ReportingDateUtils.isoDate(d!);
        workingDates.add(iso);
        if (!dailySummaries.containsKey(iso) && dr.summary.isNotEmpty) {
          dailySummaries[iso] = dr.summary;
        }
      }
    }

    final scopedActivities = state.activities.where((a) {
      if (targetProjectIds.isNotEmpty &&
          a.projectId.isNotEmpty &&
          !targetProjectIds.contains(a.projectId)) {
        return false;
      }
      return true;
    }).toList();

    final completed = <String>[];
    final pending = <String>[];
    for (final a in scopedActivities) {
      final st = a.status.toLowerCase();
      if (st == 'completed' || st == 'done') {
        completed.add(a.name);
      } else {
        pending.add('${a.name} (${a.status})');
      }
    }
    final plannedPct = scopedActivities.isEmpty ? 0.0 : 100.0;
    final actualPct = scopedActivities.isEmpty
        ? 0.0
        : (completed.length / scopedActivities.length) * 100.0;

    final scopedInspections = state.inspections.where((insp) {
      if (siteId != null && siteId.isNotEmpty && insp.siteId != siteId) {
        return false;
      }
      if (targetSiteIds.isNotEmpty &&
          insp.siteId.isNotEmpty &&
          !targetSiteIds.contains(insp.siteId)) {
        return false;
      }
      final d = insp.inspectedAt ?? insp.createdAt;
      return d == null || ReportingDateUtils.isWithinRange(d, start, end);
    }).toList();

    final qualityPassed = scopedInspections
        .where((i) => i.result.toLowerCase().contains('pass'))
        .length;
    final qualityFailed = scopedInspections
        .where((i) => i.result.toLowerCase().contains('fail'))
        .length;
    final safetyObs = scopedInspections
        .where((i) => i.category.toLowerCase().contains('safety'))
        .length;

    final scopedIssues = state.issues.where((iss) {
      if (targetProjectIds.isNotEmpty &&
          iss.projectId.isNotEmpty &&
          !targetProjectIds.contains(iss.projectId)) {
        return false;
      }
      if (siteId != null &&
          siteId.isNotEmpty &&
          iss.siteId.isNotEmpty &&
          iss.siteId != siteId) {
        return false;
      }
      final d = iss.createdAt ?? iss.updatedAt;
      return d == null || ReportingDateUtils.isWithinRange(d, start, end);
    }).toList();
    final openIssues = scopedIssues
        .where(
          (i) =>
              i.status.toLowerCase() != 'resolved' &&
              i.status.toLowerCase() != 'closed',
        )
        .length;
    final resolvedIssues = scopedIssues.length - openIssues;

    final scopedPhotos = state.sitePhotos.where((ph) {
      if (siteId != null && siteId.isNotEmpty && ph.siteId != siteId) {
        return false;
      }
      if (targetSiteIds.isNotEmpty &&
          ph.siteId.isNotEmpty &&
          !targetSiteIds.contains(ph.siteId)) {
        return false;
      }
      final d = ph.createdAt;
      return d == null || ReportingDateUtils.isWithinRange(d, start, end);
    }).length;

    // Fetch existing backend reports for pending approvals + optional monthly comparison
    final allBackendReports = <Map<String, dynamic>>[];
    for (final pid in targetProjectIds.take(8)) {
      try {
        final list = await _api.weeklyReports(pid);
        allBackendReports.addAll(list);
      } catch (_) {}
    }

    final pendingApprovals = allBackendReports.where((r) {
      final st = '${r['status'] ?? ''}'.toLowerCase();
      return st == 'submitted' || st == 'pending' || st == 'pending_review';
    }).length;

    MonthlyComparisonData? comparison;
    if (includePreviousMonthComparison) {
      comparison = _computePreviousMonthComparison(
        state: state,
        currentStart: start,
        currentEnd: end,
        targetProjectIds: targetProjectIds,
        siteId: siteId,
        currentCementUsed: cementUsed,
        currentCompletedActivities: completed.length,
        currentIssuesCount: scopedIssues.length,
        currentInspectionsCount: scopedInspections.length,
        allBackendReports: allBackendReports,
      );
    }

    final closing = cementOpen + cementRec - cementUsed;

    return AggregatedReportData(
      startDate: start,
      endDate: end,
      calendarDays: daysCount,
      workingDaysRepresented: workingDates.length,
      dailySummaries: dailySummaries,
      completedActivities: completed,
      pendingActivities: pending,
      plannedProgressPct: plannedPct,
      actualProgressPct: actualPct,
      cementOpening: cementOpen,
      cementReceived: cementRec,
      cementUsed: cementUsed,
      cementClosing: closing,
      materialsCount: state.materials.length,
      materialNames: [for (final m in state.materials.take(15)) m.name],
      tradeManDays: tradeTotals,
      totalManDays: totalManDays,
      photoCount: scopedPhotos,
      documentsCount: docsCount,
      qualityTotal: scopedInspections.length,
      qualityPassed: qualityPassed,
      qualityFailed: qualityFailed,
      safetyObservations: safetyObs,
      openIssues: openIssues,
      resolvedIssues: resolvedIssues,
      pendingApprovalsCount: pendingApprovals,
      comparison: comparison,
      errors: errors,
    );
  }

  MonthlyComparisonData? _computePreviousMonthComparison({
    required AppState state,
    required DateTime currentStart,
    required DateTime currentEnd,
    required Set<String> targetProjectIds,
    required String? siteId,
    required double currentCementUsed,
    required int currentCompletedActivities,
    required int currentIssuesCount,
    required int currentInspectionsCount,
    required List<Map<String, dynamic>> allBackendReports,
  }) {
    final prev = ReportingDateUtils.previousMonth(
      currentStart.year,
      currentStart.month,
    );
    final prevRange = ReportingDateUtils.monthlyRange(prev.year, prev.month);

    final prevReports = allBackendReports.where((r) {
      final d = ReportingDateUtils.tryParseDate(
        r['weekStartDate'] ?? r['week_start'] ?? r['start_date'],
      );
      return ReportingDateUtils.isWithinRange(
        d,
        prevRange.start,
        prevRange.end,
      );
    }).toList();

    final curReports = allBackendReports.where((r) {
      final d = ReportingDateUtils.tryParseDate(
        r['weekStartDate'] ?? r['week_start'] ?? r['start_date'],
      );
      return ReportingDateUtils.isWithinRange(d, currentStart, currentEnd);
    }).toList();

    final prevIssues = state.issues.where((iss) {
      if (targetProjectIds.isNotEmpty &&
          iss.projectId.isNotEmpty &&
          !targetProjectIds.contains(iss.projectId)) {
        return false;
      }
      final d = iss.createdAt ?? iss.updatedAt;
      return ReportingDateUtils.isWithinRange(
        d,
        prevRange.start,
        prevRange.end,
      );
    }).length;

    final prevInspections = state.inspections.where((insp) {
      if (siteId != null && siteId.isNotEmpty && insp.siteId != siteId) {
        return false;
      }
      final d = insp.inspectedAt ?? insp.createdAt;
      return ReportingDateUtils.isWithinRange(
        d,
        prevRange.start,
        prevRange.end,
      );
    }).length;

    // Require actual historical records in the previous month before showing comparison
    final hasHistoricalData =
        prevReports.isNotEmpty || prevIssues > 0 || prevInspections > 0;
    if (!hasHistoricalData) return null;

    var prevCement = 0.0;
    for (final r in prevReports) {
      final cem = r['cement'] ?? r['cement_reconciliation'];
      if (cem is Map) {
        prevCement +=
            double.tryParse('${cem['used'] ?? cem['cement_used'] ?? 0}') ?? 0;
      }
    }

    return MonthlyComparisonData(
      previousLabel: '${prev.year}-${prev.month.toString().padLeft(2, '0')}',
      currentLabel:
          '${currentStart.year}-${currentStart.month.toString().padLeft(2, '0')}',
      previousReportsCount: prevReports.length,
      currentReportsCount: curReports.length,
      previousCompletedActivities: 0,
      currentCompletedActivities: currentCompletedActivities,
      previousCementUsed: prevCement,
      currentCementUsed: currentCementUsed,
      previousIssuesCount: prevIssues,
      currentIssuesCount: currentIssuesCount,
      previousInspectionsCount: prevInspections,
      currentInspectionsCount: currentInspectionsCount,
    );
  }

  Future<Map<String, dynamic>> saveOrSubmitReport({
    required ReportingType type,
    required String projectId,
    required String siteId,
    required String title,
    required String summary,
    required DateTime startDate,
    required DateTime endDate,
    required Map<String, dynamic> sections,
    String? existingReportId,
    required bool submit,
  }) async {
    final payload = <String, dynamic>{
      'siteId': siteId,
      'title': title,
      'summary': summary,
      'reportType': type.key,
      'weekStartDate': ReportingDateUtils.isoDate(startDate),
      'weekEndDate': ReportingDateUtils.isoDate(endDate),
      'status': 'draft',
      'sections': {'reportType': type.key, ...sections},
    };
    final eventId = LiteOfflineStore.instance.newClientEventId();
    final saved = existingReportId != null && existingReportId.isNotEmpty
        ? await _api.updateWeeklyReport(
            projectId,
            existingReportId,
            payload,
            clientEventId: eventId,
          )
        : await _api.createWeeklyReport(
            projectId,
            payload,
            clientEventId: eventId,
          );
    final reportId =
        '${saved['id'] ?? saved['report_id'] ?? existingReportId ?? ''}';
    if (submit && reportId.isNotEmpty) {
      return _api.submitWeeklyReport(projectId, reportId);
    }
    return saved;
  }

  static String draftStorageKey(ReportingType type, String scopeId) =>
      'iris_report_draft_${type.key}_${scopeId.isEmpty ? 'none' : scopeId}';

  static Future<void> persistLocalDraft(
    ReportingType type,
    String scopeId,
    Map<String, dynamic> draft,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(draftStorageKey(type, scopeId), jsonEncode(draft));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> restoreLocalDraft(
    ReportingType type,
    String scopeId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(draftStorageKey(type, scopeId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearLocalDraft(
    ReportingType type,
    String scopeId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(draftStorageKey(type, scopeId));
    } catch (_) {}
  }
}
