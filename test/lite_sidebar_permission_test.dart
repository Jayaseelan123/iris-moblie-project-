import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/auth/rbac_permissions.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_sidebar_drawer.dart';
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
    expect(labels, containsAll([
      'Overview',
      'Operations',
      'Notifications',
      'Zones',
      'Sites',
      'Team',
      'Drawings',
      'Daily Logs',
      'Weekly Reports',
      'Trade Bills',
      'Purchase Management',
      'Storage Management',
      'Tools',
      'Learning',
      'Settings',
    ]));
    expect(labels, isNot(contains('Plan')));
  });
}
