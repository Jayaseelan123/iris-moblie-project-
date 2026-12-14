import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/site_update/site_update_screen.dart';
import 'package:provider/provider.dart';

void main() {
  SiteItem buildSite() => SiteItem(
        id: 'site-1',
        name: 'Karthik House',
        ZoneId: 'proj-1',
        ZoneName: 'Karthik Residence',
        location: 'Chennai',
        supervisor: 'Karthik',
        progress: 0.4,
        activeWorkers: 12,
        status: 'Active',
        gpsCoordinates: '',
        lastUpdated: 'Today',
      );

  testWidgets('Confirm Daily Site Diary renders actual aggregated metrics and cancels cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final site = buildSite();
    final today = DateTime.now();
    final state = AppState();
    state.seedForTest(
      sites: [site],
      attendance: [
        AttendanceRecord(
          id: 'att-1',
          siteId: 'site-1',
          workerId: 'w-1',
          date: today,
          status: 'present',
        ),
        AttendanceRecord(
          id: 'att-1', // duplicate ID should not double-count
          siteId: 'site-1',
          workerId: 'w-1',
          date: today,
          status: 'present',
        ),
        AttendanceRecord(
          id: 'att-2',
          siteId: 'site-1',
          workerId: 'w-2',
          date: today,
          status: 'present',
        ),
      ],
      activities: const [
        ActivityRecord(
          id: 'act-1',
          siteId: 'site-1',
          ZoneId: 'proj-1',
          name: 'Footing Concrete',
          status: 'completed',
        ),
        ActivityRecord(
          id: 'act-2',
          siteId: 'site-1',
          ZoneId: 'proj-1',
          name: 'Column Rebar',
          status: 'in_progress',
        ),
      ],
      issues: const [
        IssueRecord(
          id: 'iss-1',
          siteId: 'site-1',
          ZoneId: 'proj-1',
          title: 'Missing guardrail',
          severity: 'high',
          status: 'open',
        ),
      ],
      materials: [
        MaterialItem(
          id: 'mat-1',
          name: 'Cement',
          quantity: '5',
          unit: 'bags',
          status: 'Low Stock',
          category: 'Cement',
          lastUpdated: 'Today',
        ),
        MaterialItem(
          id: 'mat-2',
          name: 'Steel',
          quantity: '20',
          unit: 'tons',
          status: 'In Stock',
          category: 'Steel',
          lastUpdated: 'Today',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: SiteUpdateScreen(site: site)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('📖 Daily Site Diary'));
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    expect(find.descendant(of: sheet, matching: find.text('📖 Confirm Daily Site Diary')), findsOneWidget);
    expect(
      find.descendant(
        of: sheet,
        matching: find.text("Confirm and seal today's site activities into the permanent daily diary audit ledger."),
      ),
      findsOneWidget,
    );
    expect(find.descendant(of: sheet, matching: find.text('Workforce Present:')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Completed Tasks:')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('1 / 2')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Active Issues:')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('1')), findsNWidgets(2)); // 1 Active Issue + 1 Material Stock Alert
    expect(find.descendant(of: sheet, matching: find.text('Material Stock Alerts:')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.byIcon(Icons.warning_amber_rounded)), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Cancel')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Confirm & Commit Daily Diary')), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('📖 Confirm Daily Site Diary'), findsNothing);
  });

  testWidgets('Daily Site Diary opens existing report instead of creating a duplicate',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final site = buildSite();
    final today = DateTime.now();
    final state = AppState();
    state.seedForTest(
      sites: [site],
      dailyReports: [
        DailyReportRecord(
          id: 'rep-1',
          siteId: 'site-1',
          reportDate: today,
          status: 'confirmed',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: SiteUpdateScreen(site: site)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('📖 Daily Site Diary'));
    await tester.pumpAndSettle();

    // Existing same-day diary opens Daily Report screen instead of a new commit sheet.
    expect(find.text('📖 Confirm Daily Site Diary'), findsNothing);
    expect(
      find.textContaining("Today's diary already exists"),
      findsOneWidget,
    );
  });
}
