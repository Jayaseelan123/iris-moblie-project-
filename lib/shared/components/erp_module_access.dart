import '../../core/auth/rbac_permissions.dart';
import '../../core/providers/app_state.dart';

/// Shared ERP module visibility — keep drawer and ModulesScreen in sync.
enum ErpModule {
  dashboard,
  operations,
  projects,
  sites,
  finance,
  procurement,
  workforce,
  claims,
  approvals,
  team,
  auditLogs,
}

class ErpModuleAccess {
  ErpModuleAccess._();

  static bool canView(AppState state, ErpModule module) {
    switch (module) {
      case ErpModule.dashboard:
        return true;
      case ErpModule.operations:
        return state.hasAnyPermission(const [
          AppPermission.executionView,
          AppPermission.executionDailyReportCreate,
          AppPermission.executionProgressUpdate,
          AppPermission.qaqcNcrView,
          AppPermission.safetyAuditView,
        ]);
      case ErpModule.projects:
        return state.hasPermission(AppPermission.projectView);
      case ErpModule.sites:
        return state.hasAnyPermission(const [
          AppPermission.projectView,
          AppPermission.executionView,
        ]);
      case ErpModule.finance:
        return state.hasPermission(AppPermission.financeBudgetView);
      case ErpModule.procurement:
        return state.hasAnyPermission(const [
              AppPermission.procurementRequestReview,
              AppPermission.procurementPoCreate,
              AppPermission.procurementPoApprove,
              AppPermission.procurementVendorManage,
            ]) &&
            !state.isModuleDisabled('Purchase orders') &&
            !state.isModuleDisabled('procurement');
      case ErpModule.workforce:
        return state.hasAnyPermission(const [
          AppPermission.labourWorkerManage,
          AppPermission.labourAttendanceReview,
          AppPermission.financeBudgetView,
        ]);
      case ErpModule.claims:
        return state.hasAnyPermission(const [
          AppPermission.boqApprove,
          AppPermission.financeInvoiceReview,
          AppPermission.financeInvoiceCreate,
        ]);
      case ErpModule.approvals:
        return state.hasAnyPermission(const [
          AppPermission.boqApprove,
          AppPermission.procurementRequestReview,
          AppPermission.procurementPoApprove,
          AppPermission.financeInvoiceReview,
          AppPermission.financeInvoiceApprove,
          AppPermission.designApprove,
        ]);
      case ErpModule.team:
        return state.hasPermission(AppPermission.membershipView);
      case ErpModule.auditLogs:
        return state.hasPermission(AppPermission.auditLogView);
    }
  }

  static List<ErpModule> visible(AppState state) => [
        for (final m in ErpModule.values)
          if (canView(state, m)) m,
      ];
}
