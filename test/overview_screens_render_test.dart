// Renders every overview screen with FIXTURE records at phone width and checks
// that the figures shown are the ones calculated from those records.
// No database is contacted.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/ai_brain/ask_iris_screen.dart';
import 'package:fudho_app/features/ai_brain/risk_alerts_screen.dart';
import 'package:fudho_app/features/approvals/approvals_screen.dart';
import 'package:fudho_app/features/audit_logs/audit_logs_screen.dart';
import 'package:fudho_app/features/claims/claims_screen.dart';
import 'package:fudho_app/features/dashboard/dashboard_screen.dart';
import 'package:fudho_app/features/finance/finance_screen.dart';
import 'package:fudho_app/features/materials/materials_screen.dart';
import 'package:fudho_app/features/modules/modules_screen.dart';
import 'package:fudho_app/features/operations/operations_screen.dart';
import 'package:fudho_app/features/overview/overview_screen.dart';
import 'package:fudho_app/features/procurement/procurement_screen.dart';
import 'package:fudho_app/features/profile/profile_screen.dart';
import 'package:fudho_app/features/Zones/Zone_details_screen.dart';
import 'package:fudho_app/features/Zones/Zones_screen.dart';
import 'package:fudho_app/features/reports/reports_screen.dart';
import 'package:fudho_app/features/site_update/daily_report_screen.dart';
import 'package:fudho_app/features/site_update/site_update_screen.dart';
import 'package:fudho_app/features/sites/sites_screen.dart';
import 'package:fudho_app/features/users/users_screen.dart';
import 'package:fudho_app/features/workforce/workforce_screen.dart';
import 'package:fudho_app/navigation/main_navigation_shell.dart';
import 'package:provider/provider.dart';

final today = DateTime.now();
String day(int ago) {
  final d = today.subtract(Duration(days: ago));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

AppState seeded({UserRole role = UserRole.organizationAdmin}) {
  Zone Zone(String id, String status) => Zone.fromJson({
        'id': id,
        'name': 'Fixture Zone $id',
        'status': status,
        'contract_value': 2500000,
      });
  SiteItem site(String id, String ZoneId) => SiteItem.fromJson({
        'id': id,
        'name': 'Fixture Site $id',
        'Zone_id': ZoneId,
        'status': 'active',
        'Zones': {'name': 'Fixture Zone $ZoneId'},
      });

  return AppState()
    ..switchRole(role)
    ..seedForTest(
      Zones: [Zone('A', 'active'), Zone('B', 'completed'), Zone('C', 'active')],
      sites: [site('S1', 'A'), site('S2', 'A')],
      members: [
        Employee.fromJson({
          'user_id': 'u1',
          'role_id': 'Zone_manager',
          'users': {'name': 'Fixture Member', 'email': 'member@example.test', 'status': 'active'},
        }),
      ],
      invoices: [
        ClientInvoice.fromJson({'id': 'i1', 'invoice_number': 'INV-1', 'total_amount': 150000, 'paid_amount': 50000, 'status': 'overdue'}),
      ],
      purchaseOrders: [
        ProcurementItem.fromJson({'id': 'p1', 'po_number': 'PO-1', 'total_amount': 70000, 'status': 'approved', 'Zone_id': 'A', 'Zones': {'name': 'Fixture Zone A'}}),
        ProcurementItem.fromJson({'id': 'p2', 'po_number': 'PO-2', 'total_amount': 999, 'status': 'submitted'}),
      ],
      wages: [
        WagePayable.fromJson({'id': 'w1', 'payable_number': 'WP-1', 'net_amount': 4000, 'status': 'settled'}),
        WagePayable.fromJson({'id': 'w2', 'payable_number': 'WP-2', 'net_amount': 600, 'status': 'submitted'}),
      ],
      claims: [
        ClaimItem.fromJson({'id': 'c1', 'claim_number': 'CLM-1', 'total_amount': 8000, 'status': 'submitted'}),
      ],
      subcontractorInvoices: [
        SubcontractorInvoice.fromJson({'id': 's1', 'invoice_number': 'SUB-1', 'total_amount': 12000, 'paid_amount': 2000, 'status': 'approved'}),
      ],
      siteExpenses: [
        SiteExpense.fromJson({'id': 'e1', 'site_id': 'S1', 'Zone_id': 'A', 'amount': 2500, 'status': 'approved', 'description': 'Fixture fuel'}),
      ],
      attendance: [
        for (var n = 0; n < 3; n++)
          AttendanceRecord.fromJson({'id': 'a$n', 'site_id': 'S1', 'attendance_date': day(0), 'status': n < 2 ? 'present' : 'absent'}),
      ],
      dailyReports: [
        DailyReportRecord.fromJson({'id': 'r1', 'site_id': 'S1', 'report_date': day(0), 'status': 'submitted'}),
      ],
      activities: [
        ActivityRecord.fromJson({'id': 'ac1', 'site_id': 'S1', 'Zone_id': 'A', 'name': 'Fixture slab work', 'status': 'in_progress'}),
      ],
      issues: [
        IssueRecord.fromJson({'id': 'is1', 'site_id': 'S1', 'Zone_id': 'A', 'title': 'Fixture open issue', 'status': 'open', 'severity': 'high'}),
        IssueRecord.fromJson({'id': 'is2', 'title': 'Fixture closed issue', 'status': 'resolved'}),
      ],
      budgets: [
        BudgetRecord.fromJson({'id': 'b1', 'Zone_id': 'A', 'version': 1, 'amount': 100000}),
      ],
      auditLogs: [
        AuditLogItem.fromJson({'id': 'log-1', 'action': 'Zone.create', 'resource_type': 'Zone', 'resource_id': '6b67b185-621d-4e4e-a120-0fcda0e303f8', 'created_at': today.toIso8601String()}),
      ],
      auditLogTotal: 1234,
    );
}

Future<void> pumpScreen(WidgetTester tester, Widget screen, AppState state,
    {double width = 390}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(home: screen),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// Scrolls the whole page so that every lazily built widget is laid out.
Future<void> scrollThrough(WidgetTester tester) async {
  final scrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down);
  if (scrollable.evaluate().isEmpty) return;
  for (var i = 0; i < 12; i++) {
    await tester.drag(scrollable.first, const Offset(0, -600),
        warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final screens = <String, Widget Function(AppState)>{
    'Dashboard': (_) => const DashboardScreen(),
    'Overview': (_) => const OverviewScreen(),
    'Operations': (_) => const OperationsScreen(),
    'Zones': (_) => const ZonesScreen(),
    'ZoneDetails': (s) => ZoneDetailsScreen(Zone: s.Zones.first),
    'Sites': (_) => const SitesScreen(),
    'SiteConsole': (s) => SiteUpdateScreen(site: s.sites.first),
    'DailyReport': (_) => const DailyReportScreen(siteId: 'S1'),
    'Finance': (_) => const FinanceScreen(),
    'Procurement': (_) => const ProcurementScreen(),
    'Workforce': (_) => const WorkforceScreen(),
    'Claims': (_) => const ClaimsScreen(),
    'Approvals': (_) => const ApprovalsScreen(),
    'Team': (_) => const UsersScreen(),
    'AuditLogs': (_) => const AuditLogsScreen(),
    'Reports': (_) => const ReportsScreen(),
    'RiskAlerts': (_) => const RiskAlertsScreen(),
    'Modules': (_) => const ModulesScreen(),
    'Profile': (_) => const ProfileScreen(),
    'Materials': (_) => const MaterialsScreen(),
    'AskIris': (_) => const AskIrisScreen(),
    'Shell': (_) => const MainNavigationShell(),
  };

  for (final entry in screens.entries) {
    for (final width in [360.0, 430.0, 1280.0]) {
      testWidgets('${entry.key} renders populated data at ${width.toInt()}px',
          (tester) async {
        final state = seeded();
        await pumpScreen(tester, entry.value(state), state, width: width);
        await scrollThrough(tester);
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets('${entry.key} renders before any data has loaded',
        (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      if (entry.key == 'ZoneDetails' || entry.key == 'SiteConsole') return;
      await pumpScreen(tester, entry.value(state), state, width: 360);
      await scrollThrough(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Zone console tabs render for admin and team member',
      (tester) async {
    for (final role in [UserRole.organizationAdmin, UserRole.siteManager]) {
      final state = seeded(role: role);
      await pumpScreen(tester,
          ZoneDetailsScreen(Zone: state.Zones.first), state,
          width: 360);
      for (final tab in [
        '1 Takeoff',
        '2 Specifications',
        '3 BOQ',
        '4 Estimate & Approval',
        '5 Budget & Procurement',
        'Cost Variance',
      ]) {
        await tester.ensureVisible(find.widgetWithText(Tab, tab));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(Tab, tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$tab as $role');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  group('Displayed figures match the records', () {
    testWidgets('Dashboard KPIs', (tester) async {
      final state = seeded();
      await pumpScreen(tester, const DashboardScreen(), state);
      expect(find.text('3'), findsWidgets); // Zones
      expect(find.text('2 active in execution'), findsOneWidget);
      expect(find.text('2 active in field'), findsOneWidget);
      expect(find.text('1234'), findsWidgets); // exact audit count, not page size
      expect(find.textContaining('Infrys'), findsNothing);
    });

    testWidgets('Finance receivables and remaining tabs without Ledger & Commitments', (tester) async {
      final state = seeded();
      await pumpScreen(tester, const FinanceScreen(), state);
      expect(find.text('₹1,50,000.00'), findsWidgets);
      expect(find.text('₹1,00,000.00'), findsWidgets);
      expect(find.text('₹50,000.00'), findsWidgets);

      expect(find.text('Client Invoices (AR)'), findsOneWidget);
      expect(find.text('Supplier Bills (AP)'), findsOneWidget);
      expect(find.text('Cash Float'), findsOneWidget);
      expect(find.text('Payments'), findsOneWidget);
      expect(find.text('Subcontracts'), findsOneWidget);
      expect(find.text('Ledger & Expenses'), findsNothing);
      expect(find.text('Commitments'), findsNothing);
    });

    testWidgets('Operations shows the same commitment figures', (tester) async {
      final state = seeded();
      await pumpScreen(tester, const OperationsScreen(), state, width: 1280);
      expect(find.text('2 / 2 active sites'), findsOneWidget);
      expect(find.text('1 missing / stale'), findsOneWidget);
      expect(find.text('1 open issues'), findsOneWidget);
      expect(find.text('2 present'), findsOneWidget);
      expect(find.text('₹70,000.00'), findsOneWidget);
      expect(find.text('₹4,000.00'), findsOneWidget);
    });

    testWidgets('Operations hides company finance from team members',
        (tester) async {
      final state = seeded(role: UserRole.siteManager);
      await pumpScreen(tester, const OperationsScreen(), state, width: 1280);
      expect(find.text('Financial Commitments & Actuals'), findsNothing);
      expect(find.text('Approved Expenses'), findsNothing);
    });

    testWidgets('Zone budget tab counts only that Zone, by id',
        (tester) async {
      final state = seeded();
      await pumpScreen(tester,
          ZoneDetailsScreen(Zone: state.Zones.first), state,
          width: 800);
      final tab = find.widgetWithText(Tab, '5 Budget & Procurement');
      await tester.ensureVisible(tab);
      await tester.pumpAndSettle();
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(find.text('₹1,00,000.00'), findsOneWidget); // budget
      expect(find.text('₹70,000.00'), findsWidgets); // committed
      expect(find.text('₹30,000.00'), findsOneWidget); // remaining
      expect(find.text('PO-2'), findsNothing); // belongs to no Zone
    });

    testWidgets('Approvals lists only records awaiting a decision',
        (tester) async {
      final state = seeded();
      await pumpScreen(tester, const ApprovalsScreen(), state, width: 800);
      expect(find.text('Unified Decision & Approval Inbox'), findsOneWidget);
      expect(find.text('PO-2'), findsOneWidget);
      expect(find.text('PO-1'), findsNothing);
    });

    testWidgets('Team member cannot open admin-only screens', (tester) async {
      for (final screen in const [
        FinanceScreen(),
        ApprovalsScreen(),
        UsersScreen(),
        AuditLogsScreen(),
      ]) {
        final state = seeded(role: UserRole.teamMember);
        await pumpScreen(tester, screen, state, width: 360);
        expect(find.text('Admin Restricted Module'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('Unloaded data is shown as a dash, not zero', (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      await pumpScreen(tester, const DashboardScreen(), state);
      expect(find.text('—'), findsWidgets);
      expect(find.text('Sign in to load organization data.'), findsOneWidget);
    });

    testWidgets('Dashboard KPI card opens its module', (tester) async {
      final state = seeded();
      await pumpScreen(tester, const DashboardScreen(), state);
      await tester.tap(find.text('Team Members').first);
      await tester.pumpAndSettle();
      expect(find.byType(UsersScreen), findsOneWidget);
    });
  });
}
