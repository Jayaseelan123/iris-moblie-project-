import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';

void main() {
  test('five Lite personas have distinct catalogs and finance rules', () {
    expect(LitePersona.values.length, 5);
    expect(LiteHeadcountTrades.trades.length, LiteHeadcountTrades.requiredCount);
    expect(LiteHeadcountTrades.requiredCount, 14);

    for (final persona in LitePersona.values) {
      expect(persona.showAi, isFalse);
      final modules = LiteModuleCatalog.modulesFor(persona);
      expect(modules, isNotEmpty);
      expect(modules.contains(LiteModule.settings), isTrue);
      expect(modules.contains(LiteModule.notifications), isTrue);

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
      contains(LiteModule.operations),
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
      LitePersonaResolver.normalizeRoleId('finance_manager'),
      'finance_manager',
    );
    expect(
      LitePersonaResolver.normalizeRoleId('civil_site_engineer'),
      'civil_site_engineer',
    );
  });
}
