import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/site_update/daily_report_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('DailyReportScreen renders filed reports, workforce, progress, expenses, issues, and details sheet',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final today = DateTime.now();
    final state = AppState();
    state.seedForTest(
      sites: [
        SiteItem(
          id: 'site-1',
          name: 'Karthik House',
          ZoneId: 'proj-1',
          ZoneName: 'Karthik Residence',
          location: 'Chennai',
          supervisor: 'Karthik',
          progress: 0.5,
          activeWorkers: 6,
          status: 'Active',
          gpsCoordinates: '',
          lastUpdated: 'Today',
        ),
      ],
      dailyReports: [
        DailyReportRecord(
          id: 'rep-1',
          siteId: 'site-1',
          ZoneId: 'proj-1',
          ZoneName: 'Karthik Residence',
          siteName: 'Karthik House',
          reportDate: today,
          status: 'confirmed',
          submittedBy: 'emp-1',
          preparedByName: 'Arun Kumar',
          workforceCount: 2,
          summary: 'Footing concrete pour completed.',
        ),
      ],
      attendance: [
        AttendanceRecord(id: 'att-1', siteId: 'site-1', workerId: 'w-1', date: today, status: 'present'),
        AttendanceRecord(id: 'att-2', siteId: 'site-1', workerId: 'w-2', date: today, status: 'present'),
      ],
      activities: const [
        ActivityRecord(id: 'act-1', siteId: 'site-1', ZoneId: 'proj-1', name: 'Footing Concrete', status: 'completed'),
      ],
      siteExpenses: [
        SiteExpense(
          id: 'exp-1',
          siteId: 'site-1',
          ZoneId: 'proj-1',
          amount: 1500,
          status: 'approved',
          category: 'fuel',
          description: 'DG Diesel',
          createdAt: today,
        ),
      ],
      issues: [
        IssueRecord(
          id: 'iss-1',
          siteId: 'site-1',
          ZoneId: 'proj-1',
          title: 'Scaffold tie missing',
          status: 'open',
          severity: 'high',
          description: 'North bay 2nd lift',
          createdAt: today,
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: DailyReportScreen(siteId: 'site-1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily Site Report'), findsOneWidget);
    expect(find.text('Filed Reports (1)'), findsOneWidget);
    expect(find.text('Workforce Onsite'), findsOneWidget);
    expect(find.text('2 present'), findsOneWidget);
    expect(find.text('Work Progress'), findsOneWidget);
    expect(find.text('Footing Concrete'), findsOneWidget);
    expect(find.text('Field Expenses'), findsOneWidget);
    expect(find.text('DG Diesel'), findsOneWidget);
    expect(find.text('Safety & Issues'), findsOneWidget);
    expect(find.text('Scaffold tie missing'), findsOneWidget);
    expect(find.textContaining('Could not load:'), findsNothing);

    // Tapping report row opens details bottom sheet
    await tester.tap(find.text('Confirmed'));
    await tester.pumpAndSettle();
    expect(find.text('Footing concrete pour completed.'), findsOneWidget);
  });
}
