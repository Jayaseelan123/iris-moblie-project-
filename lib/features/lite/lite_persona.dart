import '../../core/providers/app_state.dart';

/// IRIS Lite mobile personas — distinct product shells, not ERP tabs.
enum LitePersona {
  organizationAdmin,
  designTeam,
  projectManager,
  accountsManager,
  siteEngineer;

  String get title => switch (this) {
        LitePersona.organizationAdmin => 'Organization Admin',
        LitePersona.designTeam => 'Design Team',
        LitePersona.projectManager => 'Project Manager',
        LitePersona.accountsManager => 'Accounts Manager',
        LitePersona.siteEngineer => 'Site Engineer',
      };

  String get subtitle => switch (this) {
        LitePersona.organizationAdmin => 'Organization overview & control',
        LitePersona.designTeam => 'Drawings, revisions & design delivery',
        LitePersona.projectManager => 'Zone & site operations',
        LitePersona.accountsManager => 'Trade bills & financial decisions',
        LitePersona.siteEngineer => 'Site headcount, cement & daily log',
      };

  /// Trade Bills / financial modules are blocked for these personas.
  bool get canAccessFinance =>
      this == LitePersona.organizationAdmin ||
      this == LitePersona.projectManager ||
      this == LitePersona.accountsManager;

  /// Site Engineer is mobile-only by product rule.
  bool get mobileOnly => this == LitePersona.siteEngineer;

  /// AI surfaces are disabled on Lite plan.
  bool get showAi => false;
}

class LitePersonaResolver {
  LitePersonaResolver._();

  static String normalizeRoleId(String raw) {
    final r = raw.trim().toLowerCase().replaceAll(RegExp(r'[\s/\-]+'), '_');
    return switch (r) {
      'org_owner' || 'organization_owner' || 'owner' => 'organization_owner',
      'org_admin' || 'organization_admin' || 'admin' => 'organization_admin',
      'architect' ||
      'design_engineer' ||
      'architect_design_engineer' =>
        'architect_design_engineer',
      'project_manager' ||
      'main_engineer_project_manager' =>
        'project_manager',
      'finance_manager' || 'finance_admin' || 'accounts_manager' =>
        'finance_manager',
      'civil_site_engineer' ||
      'site_engineer' ||
      'civil_engineer' =>
        'civil_site_engineer',
      _ => r,
    };
  }

  /// Returns a Lite persona when the active membership maps to one of the
  /// five Lite roles; otherwise null (keep full ERP shell).
  static LitePersona? resolve(AppState state) {
    final roleId = normalizeRoleId(state.rbac.effectiveRoleId);
    return switch (roleId) {
      'organization_owner' || 'organization_admin' || 'platform_super_admin' =>
        LitePersona.organizationAdmin,
      'architect_design_engineer' => LitePersona.designTeam,
      'project_manager' => LitePersona.projectManager,
      'finance_manager' => LitePersona.accountsManager,
      'civil_site_engineer' => LitePersona.siteEngineer,
      _ => null,
    };
  }
}
