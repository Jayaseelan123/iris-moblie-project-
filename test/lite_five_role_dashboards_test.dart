import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/messaging/iris_messages.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/dashboards/lite_site_engineer_dashboard.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_navigator.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_role_shell.dart';
import 'package:fudho_app/features/lite/lite_widgets.dart';
import 'package:fudho_app/features/lite/screens/lite_calculators_screen.dart';
import 'package:provider/provider.dart';

void main() {
  test(
    'all 5 personas have distinct role-appropriate bottom navigation tabs',
    () {
      expect(
        LiteModuleCatalog.primaryTabs(LitePersona.organizationAdmin)
            .map((m) => m.tabLabel)
            .toList(),
        ['Home', 'Zones', 'Daily Log', 'Reports', 'Profile'],
      );
      expect(
        LiteModuleCatalog.primaryTabs(LitePersona.designTeam)
            .map((m) => m.tabLabel)
            .toList(),
        ['Home', 'Zones', 'Drawings', 'Learning', 'Profile'],
      );
      expect(
        LiteModuleCatalog.primaryTabs(LitePersona.projectManager)
            .map((m) => m.tabLabel)
            .toList(),
        ['Home', 'Zones', 'Drawings', 'Daily Log', 'Reports'],
      );
      expect(
        LiteModuleCatalog.primaryTabs(LitePersona.accountsManager)
            .map((m) => m.tabLabel)
            .toList(),
        ['Home', 'Reports', 'Trade Bills', 'Notifications', 'Profile'],
      );
      expect(
        LiteModuleCatalog.primaryTabs(LitePersona.siteEngineer)
            .map((m) => m.tabLabel)
            .toList(),
        ['Home', 'Checks', 'Daily Log', 'Drawings', 'Profile'],
      );
    },
  );

  testWidgets(
    '5-role NavigationBar and LiteModuleGrid render without overflow across screen sizes',
    (tester) async {
      final appState = AppState();
      addTearDown(appState.dispose);

      for (final persona in LitePersona.values) {
        final tabs = LiteModuleCatalog.authorizedPrimaryTabs(
          persona,
          financeAuthorized: persona.canAccessFinance,
        );
        for (final size in [
          const Size(320, 640),
          const Size(360, 800),
          const Size(412, 915),
        ]) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(
            ChangeNotifierProvider<AppState>.value(
              value: appState,
              child: MaterialApp(
                home: Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      LiteModuleGrid(
                        persona: persona,
                        exclude: const {LiteModule.overview},
                        onOpen: (_) {},
                      ),
                    ],
                  ),
                  bottomNavigationBar: NavigationBar(
                    selectedIndex: 0,
                    onDestinationSelected: (_) {},
                    destinations: [
                      for (final m in tabs)
                        NavigationDestination(
                          icon: Icon(m.icon),
                          label: m.tabLabel,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'LiteNavigator blocks Trade Bills for Design Team and Site Engineer',
    (tester) async {
      final appState = AppState();
      addTearDown(appState.dispose);

      for (final persona in [
        LitePersona.designTeam,
        LitePersona.siteEngineer,
      ]) {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => LiteNavigator.open(
                      ctx,
                      persona: persona,
                      module: LiteModule.tradeBills,
                    ),
                    child: const Text('Open Trade Bills'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Trade Bills'));
        await tester.pump();
        expect(find.text(IrisMessages.moduleUnavailable), findsOneWidget);
      }
    },
  );

  testWidgets(
    'LiteCalculatorsScreen lists all 5 calculators and computes Rebar Weight',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LiteCalculatorsScreen(persona: LitePersona.siteEngineer),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Civil Calculators'), findsOneWidget);
      expect(find.text('Length & Diagonal Calculator'), findsOneWidget);
      expect(find.text('Area Calculator'), findsOneWidget);
      expect(find.text('Volume Calculator'), findsOneWidget);
      expect(find.text('Concrete & Construction Calculator'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Weight & Material Calculator'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Weight & Material Calculator'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Indian Civil Unit Converter'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Indian Civil Unit Converter'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Weight & Material Calculator'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Weight & Material Calculator'));
      await tester.pumpAndSettle();
      expect(find.textContaining('IS 1786'), findsWidgets);
    },
  );

  test(
    'IrisMessages maps failures and role-specific messages consistently',
    () {
      expect(
        IrisMessages.fromFailure(const WebAccessBlockedFailure('blocked')),
        IrisMessages.webAccessBlocked,
      );
      expect(
        IrisMessages.fromFailure(
          const ForbiddenFinancialAccessFailure('blocked'),
        ),
        IrisMessages.financialBlocked,
      );
      expect(
        IrisMessages.fromFailure(const AiDisabledOnPlanFailure('disabled')),
        IrisMessages.aiDisabledOnPlan,
      );
      expect(
        IrisMessages.roleReady(LitePersona.siteEngineer),
        'Your assigned site is ready.',
      );
      expect(
        IrisMessages.roleSuccess(LitePersona.accountsManager, 'bill_review'),
        IrisMessages.billReviewSubmitted,
      );
    },
  );

  testWidgets(
    'Site Engineer is blocked on web and has mobile-only dashboard with Site Checks & Live Photos',
    (tester) async {
      final appState = AppState();
      appState.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'Chennai Zone',
            location: 'Chennai',
            progress: 50,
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
            projectName: 'Chennai Zone',
            location: 'Chennai',
            supervisor: '',
            progress: 50,
            activeWorkers: 12,
            status: 'active',
            gpsCoordinates: '13.0827, 80.2707',
            lastUpdated: '',
          ),
        ],
      );
      addTearDown(appState.dispose);

      // Web access blocked for Site Engineer
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: LiteRoleHome(
              persona: LitePersona.siteEngineer,
              isWebOverride: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mobile app required'), findsOneWidget);
      expect(find.text(IrisMessages.webAccessBlocked), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);

      // Dedicated Site Engineer mobile dashboard
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            key: ValueKey('site_eng_dash'),
            home: LiteSiteEngineerDashboard(
              persona: LitePersona.siteEngineer,
              initialOverview: {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Assigned Zone: Chennai Zone'), findsOneWidget);
      expect(find.text('Active Site: Block A'), findsOneWidget);
      expect(
        find.text(
          'Financial modules and Trade Bills are blocked for Site Engineer.',
        ),
        findsOneWidget,
      );
      expect(find.text('Site Checks'), findsOneWidget);
      expect(find.text('Live Site Photos'), findsOneWidget);
      expect(find.text('Daily Headcount'), findsOneWidget);
      expect(find.text('Cement Register'), findsOneWidget);
    },
  );
}
