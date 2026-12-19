import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/app/router/app_router.dart';
import 'package:fudho_app/core/auth/rbac_permissions.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_sidebar_drawer.dart';

void main() {
  test('five Lite personas have distinct catalogs and finance rules', () {
    expect(LitePersona.values.length, 5);
    expect(LiteHeadcountTrades.trades.length, LiteHeadcountTrades.requiredCount);
    expect(LiteHeadcountTrades.requiredCount, 14);

    for (final persona in LitePersona.values) {
      expect(persona.showAi, isFalse);
      final modules = LiteModuleCatalog.modulesFor(persona);
      expect(modules, isNotEmpty);
      if (persona == LitePersona.projectManager) {
        expect(modules.length, 10);
      } else {
        expect(modules.contains(LiteModule.settings), isTrue);
        expect(modules.contains(LiteModule.notifications), isTrue);
      }

      if (persona == LitePersona.designTeam ||
          persona == LitePersona.siteEngineer) {
        expect(persona.canAccessFinance, isFalse);
        expect(modules.contains(LiteModule.tradeBills), isFalse);
        expect(
          LiteModuleCatalog.allows(persona, LiteModule.tradeBills),
          isFalse,
        );
      }
    }

    expect(
      LiteModuleCatalog.modulesFor(LitePersona.organizationAdmin),
      contains(LiteModule.operations),
    );
    expect(
      LiteModuleCatalog.modulesFor(LitePersona.projectManager),
      isNot(contains(LiteModule.operations)),
    );
    expect(
      LiteModuleCatalog.modulesFor(LitePersona.siteEngineer),
      containsAll([
        LiteModule.projects,
        LiteModule.sites,
        LiteModule.siteChecks,
        LiteModule.headcount,
        LiteModule.cementRegister,
        LiteModule.dailySummary,
        LiteModule.drawings,
        LiteModule.weeklyReports,
      ]),
    );
    expect(
      LiteModuleCatalog.modulesFor(LitePersona.designTeam)
          .contains(LiteModule.operations),
      isFalse,
    );
    expect(
      LiteModuleCatalog.modulesFor(LitePersona.siteEngineer)
          .contains(LiteModule.tradeBills),
      isFalse,
    );
    expect(LitePersona.siteEngineer.mobileOnly, isTrue);

    final pmWithoutFinance = LiteModuleCatalog.authorizedModules(
      LitePersona.projectManager,
      financeAuthorized: false,
    );
    expect(pmWithoutFinance.contains(LiteModule.tradeBills), isFalse);

    final pmWithFinance = LiteModuleCatalog.authorizedModules(
      LitePersona.projectManager,
      financeAuthorized: true,
    );
    expect(pmWithFinance.contains(LiteModule.tradeBills), isTrue);
  });

  test('role id normalization maps Prompt 2 roles', () {
    expect(
      LitePersonaResolver.normalizeRoleId('organization_owner'),
      'organization_owner',
    );
    expect(
      LitePersonaResolver.normalizeRoleId('architect_design_engineer'),
      'architect_design_engineer',
    );
    expect(
      LitePersonaResolver.normalizeRoleId('project_manager'),
      'project_manager',
    );
    expect(
      LitePersonaResolver.normalizeRoleId('main_engineer_project_manager'),
      'project_manager',
    );
    expect(
      const RbacContext(
        organizationRoleId: 'main_engineer_project_manager',
      ).effectiveRoleId,
      'project_manager',
    );
    expect(
      LitePersonaResolver.normalizeRoleId('finance_manager'),
      'finance_manager',
    );
    expect(
      LitePersonaResolver.normalizeRoleId('civil_site_engineer'),
      'civil_site_engineer',
    );
  });

  test('Accounts Manager includes Team with view-only RBAC (GAP-001)', () {
    final accountsModules = LiteModuleCatalog.modulesFor(
      LitePersona.accountsManager,
    );
    expect(accountsModules, contains(LiteModule.team));

    final perms = RbacContext.permissionsForRole('finance_manager');
    expect(perms, contains(AppPermission.membershipView));
    expect(perms, isNot(contains(AppPermission.membershipInvite)));
    expect(perms, isNot(contains(AppPermission.organizationMemberManage)));
  });

  test('Project Manager financial permissions gate Trade Bills vs Purchase independently', () {
    final budgetOnly = LiteModuleCatalog.authorizedModules(
      LitePersona.projectManager,
      financeAuthorized: true,
      invoiceAuthorized: false,
      budgetAuthorized: true,
    );
    expect(budgetOnly, contains(LiteModule.purchaseManagement));
    expect(budgetOnly, isNot(contains(LiteModule.tradeBills)));

    final invoiceOnly = LiteModuleCatalog.authorizedModules(
      LitePersona.projectManager,
      financeAuthorized: true,
      invoiceAuthorized: true,
      budgetAuthorized: false,
    );
    expect(invoiceOnly, contains(LiteModule.tradeBills));
    expect(invoiceOnly, isNot(contains(LiteModule.purchaseManagement)));
  });

  test('Project Manager sidebar hides Trade Bills by default and hides Purchase without procurement/budget permissions', () {
    final defaultPmPerms = RbacContext.permissionsForRole('project_manager');
    expect(defaultPmPerms, contains(AppPermission.reportView));
    final defaultSidebar = LiteSidebarBuilder.build(
      persona: LitePersona.projectManager,
      rbac: RbacContext(
        organizationRoleId: 'project_manager',
        explicitPermissions: defaultPmPerms,
      ),
      isLoading: false,
    );
    final defaultModules = LiteSidebarBuilder.orderedFlatItems(defaultSidebar)
        .map((e) => e.module)
        .toSet();
    expect(defaultModules, isNot(contains(LiteModule.tradeBills)));
    expect(defaultModules, contains(LiteModule.purchaseManagement));

    final nonFinanceSidebar = LiteSidebarBuilder.build(
      persona: LitePersona.projectManager,
      rbac: const RbacContext(
        organizationRoleId: 'project_manager',
        explicitPermissions: {
          AppPermission.projectView,
          AppPermission.executionView,
          AppPermission.reportView,
        },
      ),
      isLoading: false,
    );
    final nonFinanceModules = LiteSidebarBuilder.orderedFlatItems(nonFinanceSidebar)
        .map((e) => e.module)
        .toSet();
    expect(nonFinanceModules, isNot(contains(LiteModule.tradeBills)));
    expect(nonFinanceModules, isNot(contains(LiteModule.purchaseManagement)));
    expect(nonFinanceModules, isNot(contains(LiteModule.purchaseWeeklyReports)));
    expect(nonFinanceModules, isNot(contains(LiteModule.purchaseMonthlyReports)));
    expect(nonFinanceModules, contains(LiteModule.weeklyReports));
  });

  test('AppRoutes.sanitizeRedirectTarget preserves /lite paths and blocks external URLs', () {
    expect(AppRoutes.sanitizeRedirectTarget('/lite/projects'), '/lite/projects');
    expect(AppRoutes.sanitizeRedirectTarget('/lite/bills'), '/lite/bills');
    expect(AppRoutes.sanitizeRedirectTarget('/dashboard'), '/dashboard');
    expect(AppRoutes.sanitizeRedirectTarget('/login'), AppRoutes.dashboard);
    expect(AppRoutes.sanitizeRedirectTarget('https://evil.com/lite'), AppRoutes.dashboard);
    expect(AppRoutes.sanitizeRedirectTarget(null), AppRoutes.dashboard);
  });
}
