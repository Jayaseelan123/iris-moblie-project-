import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/api/lite_api.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_weekly_reports_screen.dart';
import 'package:fudho_app/features/lite/weekly_reports/weekly_report_wizard_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeWeeklyReportsApi extends LiteApi {
  final List<({String projectId, Json body})> createdReports = [];
  final List<({String projectId, String reportId, Json body})> updatedReports =
      [];
  final List<({String projectId, String reportId})> submittedReports = [];
  final List<({String projectId, String reportId})> acknowledgedReports = [];
  final List<Json> storedReports = [];

  @override
  Future<List<Json>> weeklyReports(String projectId) async {
    return List<Json>.from(storedReports);
  }

  @override
  Future<Json> createWeeklyReport(
    String projectId,
    Json body, {
    String? clientEventId,
  }) async {
    createdReports.add((
      projectId: projectId,
      body: Map<String, dynamic>.from(body),
    ));
    final saved = {
      'id': 'wr-${storedReports.length + 1}',
      'project_id': projectId,
      'report_number': 'WR/2026-27/000${storedReports.length + 1}',
      ...body,
    };
    storedReports.add(saved);
    return saved;
  }

  @override
  Future<Json> updateWeeklyReport(
    String projectId,
    String reportId,
    Json body, {
    String? clientEventId,
  }) async {
    updatedReports.add((
      projectId: projectId,
      reportId: reportId,
      body: Map<String, dynamic>.from(body),
    ));
    final idx = storedReports.indexWhere((r) => '${r['id']}' == reportId);
    if (idx != -1) {
      storedReports[idx] = {...storedReports[idx], ...body};
      return storedReports[idx];
    }
    return {'id': reportId, 'project_id': projectId, ...body};
  }

  @override
  Future<Json> submitWeeklyReport(
    String projectId,
    String reportId, {
    Json body = const {},
    String? clientEventId,
  }) async {
    submittedReports.add((projectId: projectId, reportId: reportId));
    final idx = storedReports.indexWhere((r) => '${r['id']}' == reportId);
    if (idx != -1) {
      storedReports[idx] = {...storedReports[idx], 'status': 'submitted'};
      return storedReports[idx];
    }
    return {'id': reportId, 'project_id': projectId, 'status': 'submitted'};
  }

  @override
  Future<Json> acknowledgeWeeklyReport(
    String projectId,
    String reportId, {
    Json body = const {},
    String? clientEventId,
  }) async {
    acknowledgedReports.add((projectId: projectId, reportId: reportId));
    final idx = storedReports.indexWhere((r) => '${r['id']}' == reportId);
    if (idx != -1) {
      storedReports[idx] = {...storedReports[idx], 'status': 'acknowledged'};
      return storedReports[idx];
    }
    return {'id': reportId, 'project_id': projectId, 'status': 'acknowledged'};
  }

  @override
  Future<Json> dailyLog(String projectId, {String? date}) async => {
    'items': [
      {'work_date': date, 'activity': 'Footing RCC pouring & curing'},
    ],
  };

  @override
  Future<Json> cementRegister(String projectId, {String? date}) async => {
    'items': [
      {'opening': 120, 'received': 80, 'used': 50},
    ],
  };

  @override
  Future<Json> dailyHeadcount(String projectId, {String? date}) async => {
    'items': [
      {'trade': 'Mason', 'headcount': 6},
      {'trade': 'Helper', 'headcount': 10},
    ],
  };
}

void main() {
  testWidgets(
    'Organization Admin Weekly Site Reports renders exact headings, empty state, sequential register, and Zero Currency details without overflow',
    (tester) async {
      final state = AppState();
      state.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'chennai project',
            location: 'Chennai',
            progress: 40,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
      );
      addTearDown(state.dispose);

      // 1. Empty state across 320x640, 360x800, 412x915
      for (final size in [
        const Size(320, 640),
        const Size(360, 800),
        const Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MaterialApp(
              home: LiteWeeklyReportsScreen(
                persona: LitePersona.organizationAdmin,
                initialReports: [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(
        find.text('PM → Accounts Handoff · Zero Currency'),
        findsOneWidget,
      );
      expect(find.text('Weekly Site Reports'), findsWidgets);
      expect(
        find.text(
          'Auto-summed 7-day 14-trade man-days, cement reconciliation, and site photo totals.',
        ),
        findsOneWidget,
      );
      expect(find.text('chennai project'), findsOneWidget);
      expect(find.text('+ Compile Weekly Report'), findsOneWidget);
      expect(find.text('Reports (0)'), findsOneWidget);
      expect(find.text('Sequential WR/YYYY-YY/NNNN register'), findsOneWidget);
      expect(
        find.text('No weekly reports compiled for this zone yet.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text(
          'Select a weekly report to review trade man-days and cement totals.',
        ),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
          'Select a weekly report to review trade man-days and cement totals.',
        ),
        findsOneWidget,
      );

      // 2. Populated report + detail inspection (Zero Currency)
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteWeeklyReportsScreen(
              key: ValueKey('populated_reports'),
              persona: LitePersona.organizationAdmin,
              initialReports: [
                {
                  'id': 'wr1',
                  'project_id': 'p1',
                  'report_number': 'WR/2026-27/0001',
                  'week_start': '2026-03-02',
                  'week_end': '2026-03-08',
                  'status': 'draft',
                  'trades': {'Mason': 35, 'Helper': 70},
                  'cement': {'opening': 100, 'received': 50, 'used': 40},
                  'verified_photo_count': 12,
                },
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Reports (1)'), findsOneWidget);
      expect(find.text('WR/2026-27/0001'), findsOneWidget);

      await tester.ensureVisible(find.text('WR/2026-27/0001'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('WR/2026-27/0001'));
      await tester.pumpAndSettle();

      expect(find.text('7-Day 14-Trade Man-Days'), findsOneWidget);
      expect(find.text('Total: 105'), findsOneWidget);
      for (final trade in LiteHeadcountTrades.trades) {
        expect(find.text(trade), findsOneWidget);
      }
      expect(find.text('Cement Reconciliation'), findsOneWidget);
      expect(
        find.text('Closing Stock = Opening Stock + Received − Used'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Opening: 100 bags · Received: 50 bags · Used: 40 bags · Closing: 110 bags',
        ),
        findsOneWidget,
      );
      expect(find.text('12 verified live-camera GPS photo(s)'), findsOneWidget);
      expect(find.text('Submit to Accounts'), findsOneWidget);
      // Zero Currency guarantee
      expect(find.textContaining('₹'), findsNothing);
    },
  );

  testWidgets(
    'Compile Weekly Report requires a site and sends siteId in createWeeklyReport payload',
    (tester) async {
      final fakeApi = _FakeWeeklyReportsApi();
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      state.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'chennai project',
            location: 'Chennai',
            progress: 40,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
        sites: const [],
      );
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteWeeklyReportsScreen(
              persona: LitePersona.organizationAdmin,
              api: fakeApi,
              isOnlineOverride: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Without sites, compilation shows clear message instead of failing with Valid siteId is required
      await tester.tap(find.text('+ Compile Weekly Report'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No site found under "chennai project". Add a site in Zones & Sites before compiling a weekly report.',
        ),
        findsOneWidget,
      );
      expect(fakeApi.createdReports, isEmpty);

      // 2. With a site, dialog lets user select site and sends siteId
      state.seedForTest(
        projects: state.projects,
        sites: [
          SiteItem(
            id: 'site-1',
            name: 'Block A',
            projectId: 'p1',
            projectName: 'chennai project',
            location: 'Chennai',
            supervisor: '',
            progress: 0,
            activeWorkers: 0,
            status: 'active',
            gpsCoordinates: '',
            lastUpdated: '',
          ),
        ],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Compile Weekly Report'));
      await tester.pumpAndSettle();
      expect(find.text('Site *'), findsOneWidget);
      expect(find.text('Block A'), findsOneWidget);

      await tester.tap(find.text('Compile Report'));
      await tester.pumpAndSettle();

      expect(fakeApi.createdReports.length, 1);
      expect(fakeApi.createdReports.single.projectId, 'p1');
      expect(fakeApi.createdReports.single.body['siteId'], 'site-1');
      expect(
        fakeApi.createdReports.single.body['weekStartDate'],
        matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')),
      );
      expect(
        fakeApi.createdReports.single.body['weekEndDate'],
        matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')),
      );
      expect(find.text('Reports (1)'), findsOneWidget);
    },
  );

  testWidgets(
    'WeeklyReportWizardScreen supports 10 steps, cement negative balance guard, persistent local draft, Save Draft, and Submit Report',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});
      final fakeApi = _FakeWeeklyReportsApi();
      final state = AppState();
      state.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'chennai project',
            location: 'Chennai',
            progress: 40,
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
            id: 'site-1',
            name: 'Block A',
            projectId: 'p1',
            projectName: 'chennai project',
            location: 'Chennai',
            supervisor: '',
            progress: 0,
            activeWorkers: 0,
            status: 'active',
            gpsCoordinates: '',
            lastUpdated: '',
          ),
        ],
      );
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: WeeklyReportWizardScreen(
              persona: LitePersona.projectManager,
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1. Basic Info'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Executive Summary'),
        'Footing RCC and curing completed for Block A.',
      );
      await tester.pumpAndSettle();

      Future<void> tapNext() async {
        await tester.scrollUntilVisible(
          find.text('Next Step'),
          250,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next Step'));
        await tester.pumpAndSettle();
      }

      // Navigate Step 1 -> Step 4 (Materials)
      await tapNext();
      expect(find.text('2. Work Progress'), findsOneWidget);

      await tapNext();
      expect(find.text('3. Daily Summary'), findsOneWidget);

      await tapNext();
      expect(find.text('4. Materials'), findsOneWidget);

      // Enter negative cement balance: opening 10, received 5, used 50 => -35
      await tester.enterText(
        find.widgetWithText(TextField, 'Cement Opening Balance (bags)'),
        '10',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Received Quantity (bags)'),
        '5',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Used Quantity (bags)'),
        '50',
      );
      await tester.pumpAndSettle();

      // Advance to Step 10 to attempt submit -> should block with negative balance error
      for (var i = 0; i < 6; i++) {
        await tapNext();
      }
      expect(find.text('10. Final Review'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Submit Report'),
        250,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.ensureVisible(find.text('Submit Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Report'));
      await tester.pumpAndSettle();
      expect(
        find.text('Cement closing balance cannot be negative.'),
        findsOneWidget,
      );
      expect(fakeApi.submittedReports, isEmpty);

      // Fix cement closing balance via review link back to Step 4
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, '4. Cement Closing'),
          matching: find.text('Edit'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Used Quantity (bags)'),
        '8',
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Closing Balance (Opening + Received − Used): 7.0 bags',
        ),
        findsOneWidget,
      );

      // Advance one step so _persistLocalDraft() flushes the updated used=8
      await tapNext();

      // Verify local draft persists across a fresh widget mount
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: WeeklyReportWizardScreen(
              key: const ValueKey('reopened_wizard'),
              persona: LitePersona.projectManager,
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Jump to Step 4 to verify restored values
      for (var i = 0; i < 3; i++) {
        await tapNext();
      }
      expect(
        find.textContaining(
          'Closing Balance (Opening + Received − Used): 7.0 bags',
        ),
        findsOneWidget,
      );

      // Advance to Step 10 to Save Draft
      for (var i = 0; i < 6; i++) {
        await tapNext();
      }
      await tester.scrollUntilVisible(
        find.text('Save Draft'),
        250,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Draft'));
      await tester.pumpAndSettle();
      expect(fakeApi.createdReports.length, 1);
      expect(fakeApi.createdReports.single.body['status'], 'draft');

      // Re-open on Step 10 and Submit Report
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            key: const ValueKey('submit_app'),
            home: WeeklyReportWizardScreen(
              key: const ValueKey('submit_wizard'),
              persona: LitePersona.projectManager,
              existingReport: fakeApi.storedReports.single,
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 9; i++) {
        await tapNext();
      }
      await tester.scrollUntilVisible(
        find.text('Submit Report'),
        250,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.ensureVisible(find.text('Submit Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Report'));
      await tester.pumpAndSettle();
      // Confirmation dialog appears
      await tester.tap(find.text('Submit Report').last);
      await tester.pumpAndSettle();

      expect(fakeApi.updatedReports.length, 1);
      expect(fakeApi.submittedReports.length, 1);
      expect(fakeApi.submittedReports.single.reportId, 'wr-1');
    },
  );

  testWidgets(
    'Dashboard displays status summary counts, Edit Draft, Submit to Accounts, and Acknowledge Handoff via LiteApi',
    (tester) async {
      final fakeApi = _FakeWeeklyReportsApi();
      fakeApi.storedReports.add({
        'id': 'wr-1',
        'project_id': 'p1',
        'site_id': 'site-1',
        'report_number': 'WR/2026-27/0001',
        'status': 'draft',
        'period': '2026-12-01 to 2026-12-07',
        'cement': {'opening': 50, 'received': 20, 'used': 30},
        'verified_photo_count': 4,
      });

      final state = AppState();
      state.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'chennai project',
            location: 'Chennai',
            progress: 40,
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
            id: 'site-1',
            name: 'Block A',
            projectId: 'p1',
            projectName: 'chennai project',
            location: 'Chennai',
            supervisor: '',
            progress: 0,
            activeWorkers: 0,
            status: 'active',
            gpsCoordinates: '',
            lastUpdated: '',
          ),
        ],
      );
      addTearDown(state.dispose);

      await tester.binding.setSurfaceSize(const Size(1100, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteWeeklyReportsScreen(
              persona: LitePersona.organizationAdmin,
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+ Step-by-Step Report'), findsNothing);
      expect(find.text('+ Compile Weekly Report'), findsOneWidget);
      expect(find.text('Total: 1'), findsOneWidget);
      expect(find.text('Draft: 1'), findsOneWidget);

      await tester.ensureVisible(find.text('WR/2026-27/0001'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('WR/2026-27/0001'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Draft'), findsOneWidget);
      expect(find.text('Submit to Accounts'), findsOneWidget);

      await tester.ensureVisible(find.text('Submit to Accounts'));
      await tester.tap(find.text('Submit to Accounts'));
      await tester.pumpAndSettle();
      expect(fakeApi.submittedReports.length, 1);
      expect(find.text('Submitted: 1'), findsOneWidget);
      expect(find.text('Acknowledge Handoff'), findsOneWidget);

      await tester.ensureVisible(find.text('Acknowledge Handoff'));
      await tester.tap(find.text('Acknowledge Handoff'));
      await tester.pumpAndSettle();
      expect(fakeApi.acknowledgedReports.length, 1);
      expect(find.text('Acknowledged: 1'), findsOneWidget);
    },
  );
}
