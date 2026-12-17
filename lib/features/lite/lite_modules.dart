import 'package:flutter/material.dart';

import 'lite_persona.dart';

/// Catalog of Lite modules. Each persona gets its own set — never show
/// unauthorized modules via nav, search, or deep links.
enum LiteModule {
  overview,
  operations,
  projects,
  sites,
  team,
  drawings,
  dailyLogs,
  weeklyReports,
  tradeBills,
  headcount,
  cementRegister,
  dailySummary,
  siteChecks,
  learning,
  calculators,
  notifications,
  settings,
  purchaseManagement,
  storageManagement,
  purchaseWeeklyReports,
  purchaseMonthlyReports,
  storageWeeklyReports,
  storageMonthlyReports,
}

extension LiteModuleUi on LiteModule {
  String get label => switch (this) {
    LiteModule.overview => 'Overview',
    LiteModule.operations => 'Operations',
    LiteModule.projects => 'Zones',
    LiteModule.sites => 'Sites',
    LiteModule.team => 'Team',
    LiteModule.drawings => 'Drawings',
    LiteModule.dailyLogs => 'Daily Logs',
    LiteModule.weeklyReports => 'Weekly Reports',
    LiteModule.tradeBills => 'Trade Bills',
    LiteModule.headcount => 'Headcount',
    LiteModule.cementRegister => 'Cement Register',
    LiteModule.dailySummary => 'Daily Summary',
    LiteModule.siteChecks => 'Site Checks',
    LiteModule.learning => 'Learning',
    LiteModule.calculators => 'Calculators',
    LiteModule.notifications => 'Notifications',
    LiteModule.settings => 'Settings',
    LiteModule.purchaseManagement => 'Purchase Management',
    LiteModule.storageManagement => 'Storage Management',
    LiteModule.purchaseWeeklyReports => 'Purchase Weekly Reports',
    LiteModule.purchaseMonthlyReports => 'Purchase Monthly Reports',
    LiteModule.storageWeeklyReports => 'Storage Weekly Reports',
    LiteModule.storageMonthlyReports => 'Storage Monthly Reports',
  };

  IconData get icon => switch (this) {
    LiteModule.overview => Icons.dashboard_rounded,
    LiteModule.operations => Icons.construction_outlined,
    LiteModule.projects => Icons.business_center_outlined,
    LiteModule.sites => Icons.domain_rounded,
    LiteModule.team => Icons.groups_outlined,
    LiteModule.drawings => Icons.architecture_outlined,
    LiteModule.dailyLogs => Icons.menu_book_outlined,
    LiteModule.weeklyReports => Icons.calendar_view_week_outlined,
    LiteModule.tradeBills => Icons.receipt_long_outlined,
    LiteModule.headcount => Icons.groups_2_outlined,
    LiteModule.cementRegister => Icons.inventory_2_outlined,
    LiteModule.dailySummary => Icons.summarize_outlined,
    LiteModule.siteChecks => Icons.checklist_rtl_outlined,
    LiteModule.learning => Icons.school_outlined,
    LiteModule.calculators => Icons.calculate_outlined,
    LiteModule.notifications => Icons.notifications_outlined,
    LiteModule.settings => Icons.settings_outlined,
    LiteModule.purchaseManagement => Icons.shopping_bag_outlined,
    LiteModule.storageManagement => Icons.cloud_outlined,
    LiteModule.purchaseWeeklyReports => Icons.receipt_outlined,
    LiteModule.purchaseMonthlyReports => Icons.calendar_month_outlined,
    LiteModule.storageWeeklyReports => Icons.sd_storage_outlined,
    LiteModule.storageMonthlyReports => Icons.storage_outlined,
  };

  bool get isFinancial =>
      this == LiteModule.tradeBills ||
      this == LiteModule.purchaseManagement ||
      this == LiteModule.purchaseWeeklyReports ||
      this == LiteModule.purchaseMonthlyReports;

  /// Concise label for bottom navigation bars (max 5 tabs).
  String get tabLabel => switch (this) {
    LiteModule.overview => 'Home',
    LiteModule.dailyLogs || LiteModule.dailySummary => 'Daily Log',
    LiteModule.weeklyReports => 'Reports',
    LiteModule.siteChecks => 'Checks',
    LiteModule.settings => 'Profile',
    _ => label,
  };
}

class LiteModuleCatalog {
  LiteModuleCatalog._();

  static List<LiteModule> modulesFor(LitePersona persona) {
    switch (persona) {
      case LitePersona.organizationAdmin:
        return const [
          LiteModule.overview,
          LiteModule.operations,
          LiteModule.projects,
          LiteModule.sites,
          LiteModule.team,
          LiteModule.drawings,
          LiteModule.dailyLogs,
          LiteModule.weeklyReports,
          LiteModule.tradeBills,
          LiteModule.learning,
          LiteModule.calculators,
          LiteModule.notifications,
          LiteModule.settings,
          LiteModule.purchaseManagement,
          LiteModule.storageManagement,
          LiteModule.purchaseWeeklyReports,
          LiteModule.purchaseMonthlyReports,
          LiteModule.storageWeeklyReports,
          LiteModule.storageMonthlyReports,
        ];
      case LitePersona.designTeam:
        return const [
          LiteModule.overview,
          LiteModule.projects,
          LiteModule.sites,
          LiteModule.drawings,
          LiteModule.dailyLogs, // read-only where permitted
          LiteModule.learning,
          LiteModule.calculators,
          LiteModule.notifications,
          LiteModule.settings,
          LiteModule.storageManagement,
          LiteModule.storageWeeklyReports,
          LiteModule.storageMonthlyReports,
        ];
      case LitePersona.projectManager:
        return const [
          LiteModule.overview,
          LiteModule.operations,
          LiteModule.projects,
          LiteModule.sites,
          LiteModule.team,
          LiteModule.drawings,
          LiteModule.dailyLogs,
          LiteModule.weeklyReports,
          LiteModule.tradeBills,
          LiteModule.learning,
          LiteModule.calculators,
          LiteModule.notifications,
          LiteModule.settings,
          LiteModule.purchaseManagement,
          LiteModule.storageManagement,
          LiteModule.purchaseWeeklyReports,
          LiteModule.purchaseMonthlyReports,
          LiteModule.storageWeeklyReports,
          LiteModule.storageMonthlyReports,
        ];
      case LitePersona.accountsManager:
        return const [
          LiteModule.overview,
          LiteModule.projects,
          LiteModule.sites,
          LiteModule.team,
          LiteModule.weeklyReports,
          LiteModule.tradeBills,
          LiteModule.purchaseManagement,
          LiteModule.purchaseWeeklyReports,
          LiteModule.purchaseMonthlyReports,
          LiteModule.notifications,
          LiteModule.settings,
        ];
      case LitePersona.siteEngineer:
        return const [
          LiteModule.overview,
          LiteModule.projects,
          LiteModule.sites,
          LiteModule.siteChecks,
          LiteModule.headcount,
          LiteModule.cementRegister,
          LiteModule.dailySummary,
          LiteModule.drawings,
          LiteModule.weeklyReports,
          LiteModule.learning,
          LiteModule.calculators,
          LiteModule.notifications,
          LiteModule.settings,
          LiteModule.storageManagement,
          LiteModule.storageWeeklyReports,
          LiteModule.storageMonthlyReports,
        ];
    }
  }

  /// Bottom-nav primary tabs (max 5) — rest live on the home grid / More.
  static List<LiteModule> primaryTabs(LitePersona persona) {
    switch (persona) {
      case LitePersona.organizationAdmin:
        return const [
          LiteModule.overview,
          LiteModule.projects,
          LiteModule.dailyLogs,
          LiteModule.weeklyReports,
          LiteModule.settings,
        ];
      case LitePersona.designTeam:
        return const [
          LiteModule.overview,
          LiteModule.projects,
          LiteModule.drawings,
          LiteModule.learning,
          LiteModule.settings,
        ];
      case LitePersona.projectManager:
        return const [
          LiteModule.overview,
          LiteModule.projects,
          LiteModule.dailyLogs,
          LiteModule.weeklyReports,
          LiteModule.settings,
        ];
      case LitePersona.accountsManager:
        return const [
          LiteModule.overview,
          LiteModule.weeklyReports,
          LiteModule.tradeBills,
          LiteModule.notifications,
          LiteModule.settings,
        ];
      case LitePersona.siteEngineer:
        return const [
          LiteModule.overview,
          LiteModule.siteChecks,
          LiteModule.dailySummary,
          LiteModule.drawings,
          LiteModule.settings,
        ];
    }
  }

  static bool allows(LitePersona persona, LiteModule module) {
    if (module.isFinancial && !persona.canAccessFinance) return false;
    return modulesFor(persona).contains(module);
  }

  /// Persona catalog filtered by live backend permissions (e.g. PM trade bills).
  static List<LiteModule> authorizedModules(
    LitePersona persona, {
    required bool financeAuthorized,
    bool? invoiceAuthorized,
    bool? budgetAuthorized,
  }) {
    final mods = modulesFor(persona);
    if (persona != LitePersona.projectManager) return mods;
    final canTradeBills = invoiceAuthorized ?? financeAuthorized;
    final canPurchase = budgetAuthorized ?? financeAuthorized;
    if (canTradeBills && canPurchase) return mods;
    return [
      for (final m in mods)
        if (m == LiteModule.tradeBills)
          if (canTradeBills) m else ...const []
        else if (m.isFinancial)
          if (canPurchase) m else ...const []
        else
          m,
    ];
  }

  static bool moduleBlockedForUnauthorizedFinance(bool financeAuthorized) =>
      !financeAuthorized;

  static List<LiteModule> authorizedPrimaryTabs(
    LitePersona persona, {
    required bool financeAuthorized,
  }) {
    final tabs = primaryTabs(persona);
    if (persona == LitePersona.projectManager && !financeAuthorized) {
      return [
        for (final m in tabs)
          if (m != LiteModule.tradeBills) m,
      ];
    }
    return tabs;
  }
}

/// Exactly 14 trade-wise headcount fields (no worker PII).
class LiteHeadcountTrades {
  LiteHeadcountTrades._();

  static const List<String> trades = [
    'Mason',
    'Helper',
    'Carpenter',
    'Bar Bender',
    'Electrician',
    'Plumber',
    'Painter',
    'Welder',
    'Fitter',
    'Operator',
    'Supervisor',
    'Scaffolding',
    'Store Keeper',
    'Other',
  ];

  static const int requiredCount = 14;
}
