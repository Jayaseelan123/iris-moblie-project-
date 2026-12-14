import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/auth/rbac_permissions.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/dashboard/dashboard_screen.dart';
import 'package:fudho_app/features/users/users_screen.dart';
import 'package:fudho_app/shared/components/main_app_drawer.dart';
import 'package:provider/provider.dart';

void main() {
  test('Zone Manager role normalizes main_engineer_Zone_manager and enforces RBAC limits', () {
    final perms = RbacContext.permissionsForRole('main_engineer_Zone_manager');
    expect(perms.contains(AppPermission.ZoneView), isTrue);
    expect(perms.contains(AppPermission.procurementRequestReview), isTrue);
    expect(perms.contains(AppPermission.financeBudgetView), isFalse);
    expect(perms.contains(AppPermission.auditLogView), isFalse);
    expect(perms.contains(AppPermission.membershipInvite), isFalse);
  });

  testWidgets('Zone Manager sees 9 modules in drawer and Dashboard console label', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.ZoneManager);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Main Engineer / Zone Manager'), findsOneWidget);
    expect(find.text('MAIN ENGINEER / Zone MANAGER'), findsOneWidget);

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
    expect(find.text('5. Finance'), findsNothing);
    expect(find.text('6. Procurement'), findsOneWidget);
    expect(find.text('7. Workforce'), findsOneWidget);
    expect(find.text('8. Claims'), findsOneWidget);
    expect(find.text('9. Approvals'), findsOneWidget);
    expect(find.text('10. Team'), findsOneWidget);
    expect(find.text('11. Audit Logs'), findsNothing);
  });

  testWidgets('UsersScreen hides Invite Member for Zone Manager', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.ZoneManager);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: UsersScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Invite Member'), findsNothing);
  });
}
