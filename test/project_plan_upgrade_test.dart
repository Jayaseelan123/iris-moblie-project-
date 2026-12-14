import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_projects_sites_screen.dart';
import 'package:fudho_app/features/projects/project_plan_upgrade_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Plan & Upgrade appears only for Organization Admin inside Projects and enforces RBAC',
    (tester) async {
      final state = AppState();
      state.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'Chennai Zone',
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

      // Organization Admin sees Plan & Upgrade in Projects
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteProjectsSitesScreen(
              persona: LitePersona.organizationAdmin,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Plan & Upgrade'), findsOneWidget);

      // Design Team does NOT see Plan & Upgrade
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            key: ValueKey('design_team'),
            home: LiteProjectsSitesScreen(persona: LitePersona.designTeam),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Plan & Upgrade'), findsNothing);

      // ProjectPlanUpgradeScreen renders current plan for Org Admin
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            key: ValueKey('upgrade_admin'),
            home: ProjectPlanUpgradeScreen(
              persona: LitePersona.organizationAdmin,
              initialOverview: {
                'plan_code': 'lite_500',
                'subscription_status': 'active',
                'billing_cycle': 'Monthly',
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Current Active Plan'), findsOneWidget);
      expect(find.text('lite_500'), findsOneWidget);
      expect(find.text('Available Upgrade Plans'), findsOneWidget);

      // Non-admin blocked directly on ProjectPlanUpgradeScreen
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            key: ValueKey('upgrade_blocked'),
            home: ProjectPlanUpgradeScreen(
              persona: LitePersona.siteEngineer,
              initialOverview: {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Access denied. Only Organization Administrators can manage plan upgrades.',
        ),
        findsOneWidget,
      );
    },
  );
}
