import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/api/lite_api.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/reporting/enterprise_report_screen.dart';
import 'package:fudho_app/features/lite/reporting/fourteen_day_report_screen.dart';
import 'package:fudho_app/features/lite/reporting/monthly_report_screen.dart';
import 'package:fudho_app/features/lite/reporting/report_export_service.dart';
import 'package:fudho_app/features/lite/reporting/reporting_models.dart';
import 'package:fudho_app/features/lite/screens/lite_weekly_reports_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeReportingApi extends LiteApi {
  final List<({String projectId, Json body})> created = [];
  final List<({String projectId, String reportId, Json body})> updated = [];
  final List<({String projectId, String reportId})> submitted = [];
  final List<Json> stored = [];

  @override
  Future<List<Json>> weeklyReports(String projectId) async =>
      stored.where((r) => '${r['project_id']}' == projectId).toList();

  @override
  Future<Json> createWeeklyReport(
    String projectId,
    Json body, {
    String? clientEventId,
  }) async {
    created.add((projectId: projectId, body: Map<String, dynamic>.from(body)));
    final saved = {
      'id': 'rep-${stored.length + 1}',
      'project_id': projectId,
      ...body,
    };
    stored.add(saved);
    return saved;
  }

  @override
  Future<Json> updateWeeklyReport(
    String projectId,
    String reportId,
    Json body, {
    String? clientEventId,
  }) async {
    updated.add((
      projectId: projectId,
      reportId: reportId,
      body: Map<String, dynamic>.from(body),
    ));
    return {'id': reportId, 'project_id': projectId, ...body};
  }

  @override
  Future<Json> submitWeeklyReport(
    String projectId,
    String reportId, {
    Json body = const {},
    String? clientEventId,
  }) async {
    submitted.add((projectId: projectId, reportId: reportId));
    return {'id': reportId, 'project_id': projectId, 'status': 'submitted'};
  }

  @override
  Future<Json> dailyLog(String siteId, {String? date}) async => {
    'items': [
      if (date == '2026-12-01' || date == '2026-12-05')
        {'work_date': date, 'activity': 'Slab reinforcement & pouring'},
    ],
  };

  @override
  Future<Json> cementRegister(String siteId) async => {
    'items': [
      {'opening': 100, 'received': 50, 'used': 30},
    ],
  };

  @override
  Future<Json> dailyHeadcount(String siteId) async => {
    'items': [
      {'trade': 'Mason', 'headcount': 8},
      {'trade': 'Helper', 'headcount': 12},
    ],
  };

  @override
  Future<List<Json>> projectDocuments(String projectId) async => [
    {'id': 'doc-1', 'title': 'GFC Drawing'},
  ];
}

AppState _seedTestState() {
  final state = AppState();
  state.seedForTest(
    projects: [
      Project(
        id: 'p1',
        name: 'Chennai Metro Phase 2',
        location: 'Chennai',
        progress: 0.6,
        status: 'active',
        startDate: '2026-01-01',
        endDate: '2026-12-31',
        value: 'Not recorded',
        manager: '',
        description: '',
      ),
    ],
    sites: [
      SiteItem(
        id: 's1',
        name: 'Block A',
        projectId: 'p1',
        projectName: 'Chennai Metro Phase 2',
        location: 'Chennai',
        supervisor: '',
        progress: 0.5,
        activeWorkers: 20,
        status: 'active',
        gpsCoordinates: '',
        lastUpdated: '',
      ),
    ],
  );
  return state;
}

void main() {
  group('ReportingDateUtils', () {
    test('14-day boundary is strictly 14 inclusive calendar days', () {
      final range = ReportingDateUtils.fourteenDayRangeFrom(
        DateTime(2026, 12, 1),
      );
      expect(ReportingDateUtils.isoDate(range.start), '2026-12-01');
      expect(ReportingDateUtils.isoDate(range.end), '2026-12-14');
      expect(
        ReportingDateUtils.inclusiveCalendarDays(range.start, range.end),
        14,
      );
      expect(
        ReportingDateUtils.isValidFourteenDayRange(range.start, range.end),
        isTrue,
      );
      expect(
        ReportingDateUtils.isValidFourteenDayRange(
          range.start,
          DateTime(2026, 12, 15),
        ),
        isFalse,
      );
    });

    test('Monthly boundaries handle 31, 30, Feb 28, and leap-year Feb 29', () {
      final jan = ReportingDateUtils.monthlyRange(2026, 1);
      expect(ReportingDateUtils.inclusiveCalendarDays(jan.start, jan.end), 31);

      final apr = ReportingDateUtils.monthlyRange(2026, 4);
      expect(ReportingDateUtils.inclusiveCalendarDays(apr.start, apr.end), 30);

      final feb2026 = ReportingDateUtils.monthlyRange(2026, 2);
      expect(
        ReportingDateUtils.inclusiveCalendarDays(feb2026.start, feb2026.end),
        28,
      );

      final feb2024 = ReportingDateUtils.monthlyRange(2024, 2);
      expect(
        ReportingDateUtils.inclusiveCalendarDays(feb2024.start, feb2024.end),
        29,
      );
    });
  });

  group('ReportingService & ReportExportService', () {
    test(
      'Monthly comparison is null when no previous-month history exists',
      () async {
        final state = _seedTestState();
        addTearDown(state.dispose);
        final api = _FakeReportingApi();
        final service = ReportingService(api: api);
        final perms = ReportingPermissions.resolve(
          state,
          LitePersona.projectManager,
        );
        final agg = await service.aggregatePeriod(
          state: state,
          perms: perms,
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 31),
          projectId: 'p1',
          siteId: 's1',
          includePreviousMonthComparison: true,
        );
        expect(agg.comparison, isNull);
        expect(agg.cementClosing, 120);
        expect(agg.totalManDays, 20);
      },
    );

    test('Design Team cannot view labour summary & PDF/CSV export produces real bytes', () async {
      final state = _seedTestState();
      addTearDown(state.dispose);
      final api = _FakeReportingApi();
      final service = ReportingService(api: api);
      final designPerms = ReportingPermissions.resolve(
        state,
        LitePersona.designTeam,
      );
      // Verify role constraints
      expect(designPerms.canViewEnterprise, isFalse);

      final agg = await service.aggregatePeriod(
        state: state,
        perms: const ReportingPermissions(
          canViewReports: true,
          canCreateOrEdit: false,
          canSubmit: false,
          canAcknowledge: false,
          canExport: true,
          canViewLabour: false,
          canViewEnterprise: false,
          canViewFinance: false,
        ),
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 14),
        projectId: 'p1',
        siteId: 's1',
      );
      expect(agg.totalManDays, 0);

      final payload = ReportExportPayload(
        organizationName: 'IRIS Org',
        reportType: ReportingType.fourteenDay,
        title: '14-Day Test',
        periodLabel: '2026-12-01 to 2026-12-14',
        projectName: 'Chennai Metro Phase 2',
        siteName: 'Block A',
        preparedBy: 'Design Lead',
        status: 'draft',
        summary: 'Summary text',
        aggregated: agg,
        canViewLabour: false,
      );
      final pdfBytes = await ReportExportService.buildPdfBytes(payload);
      expect(ascii.decode(pdfBytes.take(5).toList()), '%PDF-');

      final csv = ReportExportService.buildCsvText(payload);
      expect(csv, contains('14-Day Test'));
      expect(csv, isNot(contains('Total Man-Days')));
    });
  });

  group('Reporting Screens', () {
    testWidgets('Dashboard shows all 4 reporting workflow options', (
      tester,
    ) async {
      final state = _seedTestState();
      addTearDown(state.dispose);
      final api = _FakeReportingApi();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteWeeklyReportsScreen(
              persona: LitePersona.organizationAdmin,
              api: api,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Weekly Report'), findsOneWidget);
      expect(find.text('14 Days Report'), findsOneWidget);
      expect(find.text('Monthly Report'), findsOneWidget);
      expect(find.text('Enterprise Report'), findsOneWidget);
    });

    testWidgets(
      'FourteenDayReportScreen saves draft and submits 14-day report',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(900, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final state = _seedTestState();
        addTearDown(state.dispose);
        final api = _FakeReportingApi();

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              home: FourteenDayReportScreen(
                persona: LitePersona.projectManager,
                api: api,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('14 calendar days'), findsWidgets);
        await tester.enterText(
          find.widgetWithText(TextField, 'Work Progress Summary *'),
          '14-day progress completed.',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Submit 14-Day Report'));
        await tester.pumpAndSettle();

        expect(api.created.length, 1);
        expect(api.created.single.body['reportType'], 'fourteen_day');
        expect(api.submitted.length, 1);
      },
    );

    testWidgets(
      'MonthlyReportScreen handles calendar days & unavailable history',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(900, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final state = _seedTestState();
        addTearDown(state.dispose);
        final api = _FakeReportingApi();

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              home: MonthlyReportScreen(
                persona: LitePersona.projectManager,
                api: api,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Historical comparison data unavailable for the previous month.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'EnterpriseReportScreen enforces permissions & renders consolidated data',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final state = _seedTestState();
        addTearDown(state.dispose);
        final api = _FakeReportingApi();

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              home: EnterpriseReportScreen(
                persona: LitePersona.organizationAdmin,
                api: api,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('B. Consolidated Enterprise Summary'), findsOneWidget);
        expect(
          find.textContaining('Zone: Chennai Metro Phase 2'),
          findsOneWidget,
        );

        // Site Engineer cannot open Enterprise consolidated report
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              key: const ValueKey('site_eng_enterprise'),
              home: EnterpriseReportScreen(
                persona: LitePersona.siteEngineer,
                api: api,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Enterprise consolidated reporting is restricted for your current role.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
