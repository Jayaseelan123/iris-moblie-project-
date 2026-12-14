import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/auth/rbac_permissions.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/dashboard/dashboard_screen.dart';
import 'package:fudho_app/features/Zones/Zones_screen.dart';
import 'package:fudho_app/shared/components/main_app_drawer.dart';
import 'package:provider/provider.dart';

void main() {
  test('Finance Manager RBAC grants financial & commercial permissions and blocks admin/engineering mutations', () {
    final perms = RbacContext.permissionsForRole('finance_manager');
    expect(perms.contains(AppPermission.financeBudgetView), isTrue);
    expect(perms.contains(AppPermission.financeBudgetUpdate), isTrue);
    expect(perms.contains(AppPermission.financeInvoiceCreate), isTrue);
    expect(perms.contains(AppPermission.financeInvoiceApprove), isTrue);
    expect(perms.contains(AppPermission.financePaymentInitiate), isTrue);
    expect(perms.contains(AppPermission.financePaymentApprove), isTrue);
    expect(perms.contains(AppPermission.procurementRequestReview), isTrue);
    expect(perms.contains(AppPermission.procurementPoApprove), isTrue);
    expect(perms.contains(AppPermission.membershipView), isTrue);
    expect(perms.contains(AppPermission.labourView), isTrue);

    expect(perms.contains(AppPermission.ZoneCreate), isFalse);
    expect(perms.contains(AppPermission.membershipInvite), isFalse);
    expect(perms.contains(AppPermission.labourWorkerManage), isFalse);
    expect(perms.contains(AppPermission.executionProgressUpdate), isFalse);
  });

  testWidgets('Finance Manager sees Finance Dashboard and 10 drawer modules', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.financeManager);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Finance Manager'), findsWidgets);
    expect(find.text('FINANCE MANAGER CONSOLE'), findsOneWidget);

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
    expect(find.text('5. Finance'), findsOneWidget);
    expect(find.text('6. Procurement'), findsOneWidget);
    expect(find.text('7. Workforce'), findsOneWidget);
    expect(find.text('8. Claims'), findsOneWidget);
    expect(find.text('9. Approvals'), findsOneWidget);
    expect(find.text('10. Team'), findsOneWidget);
  });

  testWidgets('ZonesScreen hides Create Zone for Finance Manager', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.financeManager);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: ZonesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Create Zone'), findsNothing);
    expect(find.text('Create'), findsNothing);
  });
}
