import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/navigation/main_navigation_shell.dart';
import 'package:fudho_app/shared/components/main_app_drawer.dart';
import 'package:fudho_app/features/finance/finance_screen.dart';
import 'package:fudho_app/features/users/users_screen.dart';
import 'package:fudho_app/features/audit_logs/audit_logs_screen.dart';
import 'package:fudho_app/shared/components/restricted_access_screen.dart';

void main() {
  testWidgets('Team Member sees only permitted modules in MainAppDrawer', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = AppState();
    // Switch to Team Member
    appState.switchRole(UserRole.siteManager);
    expect(appState.isTeamMember, isTrue);
    expect(appState.isOrgAdmin, isFalse);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(
          home: Scaffold(
            drawer: MainAppDrawer(),
          ),
        ),
      ),
    );

    // Open Drawer
    final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
    scaffoldState.openDrawer();
    await tester.pumpAndSettle();

    // Permitted modules must exist
    expect(find.text('1. Dashboard'), findsOneWidget);
    expect(find.text('2. Operations'), findsOneWidget);
    expect(find.text('3. Zone'), findsOneWidget);
    expect(find.text('4. Sites'), findsOneWidget);
    expect(find.text('5. Workforce'), findsOneWidget);
    expect(find.text('6. Procurement'), findsOneWidget);
    expect(find.text('7. Claims'), findsOneWidget);

    // Restricted modules must NOT exist in the Team Member drawer ("restricted module mattum tha varum")
    expect(find.text('5. Finance'), findsNothing);
    expect(find.text('9. Approvals'), findsNothing);
    expect(find.text('10. Team'), findsNothing);
    expect(find.text('11. Audit Logs'), findsNothing);
  });

  testWidgets('Organisation Admin sees all 11 modules in MainAppDrawer', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = AppState();
    appState.switchRole(UserRole.organizationAdmin);
    expect(appState.isOrgAdmin, isTrue);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(
          home: Scaffold(
            drawer: MainAppDrawer(),
          ),
        ),
      ),
    );

    // Open Drawer
    final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
    scaffoldState.openDrawer();
    await tester.pumpAndSettle();

    // All 11 modules must exist for Admin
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
    expect(find.text('11. Audit Logs'), findsOneWidget);
  });

  testWidgets('Team Member is guarded by RestrictedAccessScreen on restricted screens', (WidgetTester tester) async {
    final appState = AppState();
    appState.switchRole(UserRole.siteManager);

    // Test FinanceScreen restriction
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(
          home: FinanceScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(RestrictedAccessScreen), findsOneWidget);

    // Test UsersScreen restriction
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(
          home: UsersScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(RestrictedAccessScreen), findsOneWidget);

    // Test AuditLogsScreen restriction
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(
          home: AuditLogsScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(RestrictedAccessScreen), findsOneWidget);
  });

  testWidgets('MainNavigationShell shows Workforce instead of Finance for Team Member', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = AppState();
    appState.switchRole(UserRole.siteManager);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(
          home: MainNavigationShell(),
        ),
      ),
    );
    await tester.pump();

    // Check bottom navigation icons
    expect(find.byIcon(Icons.groups_outlined), findsWidgets);
    expect(find.byIcon(Icons.account_balance_wallet_outlined), findsNothing);
  });
}
