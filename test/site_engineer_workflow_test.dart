import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/auth/rbac_permissions.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/dashboard/dashboard_screen.dart';
import 'package:fudho_app/features/sites/sites_screen.dart';
import 'package:fudho_app/shared/components/main_app_drawer.dart';
import 'package:provider/provider.dart';

void main() {
  test('Site Engineer (civil_site_engineer) enforces operational-only RBAC permissions', () {
    final perms = RbacContext.permissionsForRole('civil_site_engineer');
    expect(perms.contains(AppPermission.ZoneView), isTrue);
    expect(perms.contains(AppPermission.executionDailyReportCreate), isTrue);
    expect(perms.contains(AppPermission.executionProgressUpdate), isTrue);
    expect(perms.contains(AppPermission.qaqcInspectionCreate), isTrue);
    expect(perms.contains(AppPermission.safetyIncidentCreate), isTrue);
    expect(perms.contains(AppPermission.procurementRequestCreate), isTrue);
    expect(perms.contains(AppPermission.labourAttendanceMark), isTrue);

    expect(perms.contains(AppPermission.ZoneCreate), isFalse);
    expect(perms.contains(AppPermission.financeBudgetView), isFalse);
    expect(perms.contains(AppPermission.procurementPoApprove), isFalse);
    expect(perms.contains(AppPermission.labourWorkerManage), isFalse);
    expect(perms.contains(AppPermission.auditLogView), isFalse);
    expect(perms.contains(AppPermission.membershipInvite), isFalse);
  });

  testWidgets('Site Engineer sees 5 primary drawer modules and Site Engineer Dashboard', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.siteManager);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Site Engineer'), findsOneWidget);
    expect(find.text('SITE ENGINEER CONSOLE'), findsOneWidget);
    expect(find.textContaining('Modules: 5'), findsOneWidget);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: Scaffold(body: MainAppDrawer(activeModuleIndex: 1))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1. Dashboard'), findsOneWidget);
    expect(find.text('2. Operations'), findsOneWidget);
    expect(find.text('3. Zone'), findsOneWidget);
    expect(find.text('4. Sites'), findsOneWidget);
    expect(find.text('9. Approvals'), findsOneWidget);

    expect(find.text('5. Finance'), findsNothing);
    expect(find.text('6. Procurement'), findsNothing);
    expect(find.text('7. Workforce'), findsNothing);
    expect(find.text('8. Claims'), findsNothing);
    expect(find.text('10. Team'), findsNothing);
    expect(find.text('11. Audit Logs'), findsNothing);
  });

  testWidgets('SitesScreen hides Add New Site for Site Engineer', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.siteManager);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: SitesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add New Site'), findsNothing);
  });
}
