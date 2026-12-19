import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/auth/rbac_permissions.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_navigator.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_sidebar_drawer.dart';
import 'package:fudho_app/features/lite/lite_widgets.dart';
import 'package:fudho_app/features/lite/screens/lite_projects_sites_screen.dart';
import 'package:provider/provider.dart';

void main() {
  test('sidebar hides all modules during loading, error, and empty permissions', () {
    const emptyRbac = RbacContext(
      organizationId: 'org-1',
      organizationRoleId: 'organization_admin',
      explicitPermissions: {},
    );

    final loading = LiteSidebarBuilder.build(
      persona: LitePersona.organizationAdmin,
      rbac: emptyRbac,
      isLoading: true,
    );
    expect(loading.status, LiteSidebarStatus.loading);
    expect(loading.groups, isEmpty);

    final errored = LiteSidebarBuilder.build(
      persona: LitePersona.organizationAdmin,
      rbac: emptyRbac,
      isLoading: false,
      error: 'Permission API failed',
    );
    expect(errored.status, LiteSidebarStatus.error);
    expect(errored.groups, isEmpty);

    final empty = LiteSidebarBuilder.build(
      persona: LitePersona.organizationAdmin,
      rbac: emptyRbac,
      isLoading: false,
      requireExplicitPermissions: true,
    );
    expect(empty.status, LiteSidebarStatus.empty);
    expect(empty.groups, isEmpty);
  });

  test('sidebar hides unauthorized modules and empty parent groups completely', () {
    // User only has design.view — Zones & Sites and financial trade/purchase
    // must be omitted. Storage (site_operations / storage reports) may remain
    // because Storage Management accepts design.view.
    const designOnly = RbacContext(
      organizationId: 'org-1',
      organizationRoleId: 'architect_design_engineer',
      explicitPermissions: {AppPermission.designView},
    );

    final result = LiteSidebarBuilder.build(
      persona: LitePersona.designTeam,
      rbac: designOnly,
      isLoading: false,
    );
    expect(result.status, LiteSidebarStatus.ready);
    final groupIds = result.groups.map((g) => g.id).toList();
    expect(groupIds, contains('design_drawings'));
    expect(groupIds, isNot(contains('Zones_sites')));

    final allModules = [
      for (final g in result.groups)
        for (final i in g.items) i.module,
    ];
    expect(allModules, contains(LiteModule.drawings));
    expect(allModules, isNot(contains(LiteModule.tradeBills)));
    expect(allModules, isNot(contains(LiteModule.purchaseManagement)));
    expect(allModules, isNot(contains(LiteModule.projects)));
    expect(allModules, isNot(contains(LiteModule.team)));
  });

  test('Design Team and Site Engineer never see Trade Bills even with finance permission', () {
    const spoofedFinance = RbacContext(
      organizationId: 'org-1',
      explicitPermissions: {
        AppPermission.projectView,
        AppPermission.designView,
        AppPermission.executionView,
        AppPermission.financeBudgetView,
        AppPermission.financeInvoiceApprove,
      },
    );

    for (final persona in [
      LitePersona.designTeam,
      LitePersona.siteEngineer,
    ]) {
      final result = LiteSidebarBuilder.build(
        persona: persona,
        rbac: spoofedFinance,
        isLoading: false,
      );
      final modules = [
        for (final g in result.groups)
          for (final i in g.items) i.module,
      ];
      expect(modules, isNot(contains(LiteModule.tradeBills)));
    }
  });

  test('Context switch rebuilds sidebar when permissions change', () {
    const orgA = RbacContext(
      organizationId: 'org-a',
      explicitPermissions: {
        AppPermission.projectView,
        AppPermission.financeBudgetView,
        AppPermission.financeInvoiceReview,
      },
    );
    const orgB = RbacContext(
      organizationId: 'org-b',
      explicitPermissions: {AppPermission.projectView},
    );

    final resA = LiteSidebarBuilder.build(
      persona: LitePersona.projectManager,
      rbac: orgA,
      isLoading: false,
    );
    final modsA = [
      for (final g in resA.groups)
        for (final i in g.items) i.module,
    ];
    expect(modsA, contains(LiteModule.tradeBills));

    final resB = LiteSidebarBuilder.build(
      persona: LitePersona.projectManager,
      rbac: orgB,
      isLoading: false,
    );
    final modsB = [
      for (final g in resB.groups)
        for (final i in g.items) i.module,
    ];
    expect(modsB, isNot(contains(LiteModule.tradeBills)));
  });

  testWidgets('LiteSidebarDrawer renders cleanly without overflow', (tester) async {
    final appState = AppState();
    addTearDown(appState.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: const MaterialApp(
          home: Scaffold(
            body: LiteSidebarDrawer(persona: LitePersona.organizationAdmin),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  test('Organization Admin with partial explicitPermissions still sees full authorized catalog', () {
    const partialAdmin = RbacContext(
      organizationId: 'org-1',
      organizationRoleId: 'organization_admin',
      explicitPermissions: {AppPermission.projectView},
    );

    final state = LiteSidebarBuilder.build(
      persona: LitePersona.organizationAdmin,
      rbac: partialAdmin,
      isLoading: false,
    );
    expect(state.status, LiteSidebarStatus.ready);
    final items = LiteSidebarBuilder.orderedFlatItems(state);
    final labels = items.map((e) => e.label).toList();
    // ISSUE-NAV-01: drawer exposes full authorized catalog, not a 10-item lock.
    expect(labels, [
      'Overview',
      'Projects',
      'Drawings',
      'Daily Logs',
      'Weekly Reports',
      'Procurement',
      'Store',
      'Trade Bills',
      'Tools',
      'Learning',
      'Team',
      'Plan',
    ]);
    expect(state.groups.length, 1);
    expect(state.groups.first.title, isEmpty);
  });

  testWidgets('All 5 role sidebars show main modules only and exclude nested subtopics', (tester) async {
    const subtopicModules = {
      LiteModule.purchaseWeeklyReports,
      LiteModule.purchaseMonthlyReports,
      LiteModule.storageWeeklyReports,
      LiteModule.storageMonthlyReports,
    };
    final roleConfigs = <LitePersona, String>{
      LitePersona.organizationAdmin: 'organization_admin',
      LitePersona.designTeam: 'architect_design_engineer',
      LitePersona.projectManager: 'project_manager',
      LitePersona.accountsManager: 'finance_manager',
      LitePersona.siteEngineer: 'civil_site_engineer',
    };

    for (final entry in roleConfigs.entries) {
      final persona = entry.key;
      final roleId = entry.value;
      final perms = RbacContext.permissionsForRole(roleId);
      final sidebarState = LiteSidebarBuilder.build(
        persona: persona,
        rbac: RbacContext(
          organizationId: 'org-1',
          organizationRoleId: roleId,
          explicitPermissions: perms,
        ),
        isLoading: false,
      );
      expect(sidebarState.status, LiteSidebarStatus.ready);
      final modules = LiteSidebarBuilder.orderedFlatItems(sidebarState)
          .map((e) => e.module)
          .toSet();
      expect(modules, contains(LiteModule.overview));
      if (persona != LitePersona.projectManager) {
        expect(modules, contains(LiteModule.settings));
      }
      for (final sub in subtopicModules) {
        expect(modules, isNot(contains(sub)));
      }

      final appState = AppState();
      addTearDown(appState.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: MaterialApp(
            home: Scaffold(
              body: LiteSidebarDrawer(
                persona: persona,
                activeModule: LiteModule.overview,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Purchase Weekly Reports'), findsNothing);
      expect(find.text('Purchase Monthly Reports'), findsNothing);
      expect(find.text('Storage Weekly Reports'), findsNothing);
      expect(find.text('Storage Monthly Reports'), findsNothing);
      expect(find.text('Operations'), findsNothing);
    }
  });

  test('Project Manager sidebar displays exact 10 authorized modules in exact order', () {
    final perms = {
      ...RbacContext.permissionsForRole('project_manager'),
      AppPermission.financeInvoiceReview,
    };
    final state = LiteSidebarBuilder.build(
      persona: LitePersona.projectManager,
      rbac: RbacContext(
        organizationId: 'org-1',
        organizationRoleId: 'project_manager',
        explicitPermissions: perms,
      ),
      isLoading: false,
    );
    expect(state.status, LiteSidebarStatus.ready);
    final items = LiteSidebarBuilder.orderedFlatItems(state);
    expect(items.map((e) => e.label).toList(), [
      'Overview',
      'Projects',
      'Drawings',
      'Daily Logs',
      'Weekly Reports',
      'Procurement',
      'Store',
      'Trade Bills',
      'Tools',
      'Learning',
    ]);
    expect(items.map((e) => e.module).toSet().length, 10);
    expect(state.groups.length, 1);
    expect(state.groups.first.title, isEmpty);

    // Other roles' restricted/extra modules must not appear in Project Manager catalog.
    final pmModules = LiteModuleCatalog.modulesFor(LitePersona.projectManager);
    expect(pmModules, isNot(contains(LiteModule.team)));
    expect(pmModules, isNot(contains(LiteModule.settings)));
    expect(pmModules, isNot(contains(LiteModule.notifications)));
    expect(pmModules, isNot(contains(LiteModule.siteChecks)));
    expect(pmModules, isNot(contains(LiteModule.headcount)));
    expect(pmModules, isNot(contains(LiteModule.cementRegister)));
    expect(pmModules, isNot(contains(LiteModule.operations)));
  });

  testWidgets(
    'Project Manager Projects redirect opens LiteProjectsSitesScreen with dynamic Project Manager header',
    (tester) async {
      final state = AppState()..switchRole(UserRole.projectManager);
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => LiteNavigator.open(
                      context,
                      persona: LitePersona.projectManager,
                      module: LiteModule.projects,
                    ),
                    child: const Text('Open PM Projects'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open PM Projects'));
      await tester.pumpAndSettle();

      expect(find.byType(LiteProjectsSitesScreen), findsOneWidget);
      expect(find.text('Projects'), findsWidgets);
      expect(find.text('Project Manager'), findsWidgets);
      expect(find.text('Organization Admin'), findsNothing);
    },
  );

  test('AppFailure.userMessage sanitizes 403 UUIDs and distinguishes 401/403/404/AI', () {
    final project403 = AppFailure.fromStatusCode(
      403,
      message:
          "Access denied: User 'e611978d-ba18-43e5-9c04-2efebd7dbb38' does not have authorized access to project 'a024df16-be0c-4c47-84b3-7125edacae69'.",
    );
    expect(project403, isA<ForbiddenFailure>());
    expect(project403.userMessage, isNot(contains('e611978d')));
    expect(project403.userMessage, isNot(contains('a024df16')));
    expect(project403.userMessage, contains('project'));

    final ai403 = AppFailure.fromStatusCode(
      403,
      code: 'AI_DISABLED_ON_PLAN',
      message: 'AI disabled',
    );
    expect(ai403, isA<AiDisabledOnPlanFailure>());
    expect(ai403.userMessage, contains('AI features are disabled'));

    final auth401 = AppFailure.fromStatusCode(401, message: 'Expired');
    expect(auth401, isA<UnauthorizedFailure>());
    expect(auth401.userMessage, contains('session has expired'));

    final missing404 = AppFailure.fromStatusCode(404, message: 'Missing');
    expect(missing404.userMessage, contains('not found'));
  });

  testWidgets(
    'LiteStateView.error renders Access Restricted for 403, Session Expired for 401, and Retry for network errors',
    (tester) async {
      final state = AppState()..switchRole(UserRole.projectManager);
      addTearDown(state.dispose);

      // 1. 403 Access Denied
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Scaffold(
              body: LiteStateView.error(
                'You do not have access to this project with your current role.',
                onRetry: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Access Restricted'), findsOneWidget);
      expect(find.text('Current role: Project Manager'), findsOneWidget);
      expect(find.text('Go to Overview'), findsOneWidget);

      // 2. 401 Session Expired
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Scaffold(
              body: LiteStateView.error(
                'Your session has expired. Please sign in again.',
                onRetry: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Session Expired'), findsOneWidget);
      expect(find.text('Refresh Session'), findsOneWidget);
      expect(find.text('Access Restricted'), findsNothing);

      // 3. Network error
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Scaffold(
              body: LiteStateView.error(
                'Network problem or timeout.',
                onRetry: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Access Restricted'), findsNothing);
    },
  );

  testWidgets(
    'LiteNavigator deep link to unauthorized module opens LiteAccessDeniedScreen with Go to Overview and Go Back',
    (tester) async {
      final state = AppState()..switchRole(UserRole.projectManager);
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => LiteNavigator.open(
                      context,
                      persona: LitePersona.projectManager,
                      module: LiteModule.team,
                      fromDeepLink: true,
                    ),
                    child: const Text('Deep Link Team'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Deep Link Team'));
      await tester.pumpAndSettle();

      expect(find.byType(LiteAccessDeniedScreen), findsOneWidget);
      expect(find.text('Access Restricted'), findsOneWidget);
      expect(find.text('Module: Team'), findsOneWidget);
      expect(find.text('Current role: Project Manager'), findsOneWidget);
      expect(find.text('Go to Overview'), findsOneWidget);
      expect(find.text('Go Back'), findsOneWidget);

      await tester.tap(find.text('Go Back'));
      await tester.pumpAndSettle();
      expect(find.byType(LiteAccessDeniedScreen), findsNothing);
    },
  );
}
