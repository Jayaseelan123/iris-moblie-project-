/// Authoritative RBAC permission codes and role-scope evaluation for IRIS Mobile.
///
/// Backend authorization and Supabase RLS remain the security boundary; this
/// layer drives UI visibility, route/action guards, and maker-checker checks
/// using backend-assigned role IDs and explicit permission codes.
class AppPermission {
  AppPermission._();

  // Zone
  static const ZoneView = 'Zone.view';
  static const ZoneCreate = 'Zone.create';
  static const ZoneUpdate = 'Zone.update';
  static const ZoneArchive = 'Zone.archive';
  static const ZoneSettingsManage = 'Zone.settings.manage';

  // Membership
  static const membershipView = 'membership.view';
  static const membershipInvite = 'membership.invite';
  static const membershipAssignRole = 'membership.assign_role';
  static const membershipRemove = 'membership.remove';

  // Design / Drawings
  static const designView = 'design.view';
  static const designUpload = 'design.upload';
  static const designRevise = 'design.revise';
  static const designReview = 'design.review';
  static const designApprove = 'design.approve';
  static const designDownload = 'design.download';

  // BOQ
  static const boqView = 'boq.view';
  static const boqCreate = 'boq.create';
  static const boqUpdate = 'boq.update';
  static const boqSubmit = 'boq.submit';
  static const boqApprove = 'boq.approve';

  // Schedule
  static const scheduleView = 'schedule.view';
  static const scheduleCreate = 'schedule.create';
  static const scheduleUpdate = 'schedule.update';
  static const scheduleBaselineApprove = 'schedule.baseline.approve';

  // Procurement
  static const procurementRequestCreate = 'procurement.request.create';
  static const procurementRequestReview = 'procurement.request.review';
  static const procurementPoCreate = 'procurement.po.create';
  static const procurementPoApprove = 'procurement.po.approve';
  static const procurementVendorManage = 'procurement.vendor.manage';

  // Labour
  static const labourView = 'labour.view';
  static const labourAttendanceMark = 'labour.attendance.mark';
  static const labourAttendanceReview = 'labour.attendance.review';
  static const labourWorkerManage = 'labour.worker.manage';

  // Execution
  static const executionView = 'execution.view';
  static const executionDailyReportCreate = 'execution.daily_report.create';
  static const executionMeasurementCreate = 'execution.measurement.create';
  static const executionProgressUpdate = 'execution.progress.update';

  // QA/QC
  static const qaqcInspectionCreate = 'qaqc.inspection.create';
  static const qaqcInspectionReview = 'qaqc.inspection.review';
  static const qaqcInspectionApprove = 'qaqc.inspection.approve';
  static const qaqcDefectManage = 'qaqc.defect.manage';

  // Safety
  static const safetyView = 'safety.view';
  static const safetyInspectionCreate = 'safety.inspection.create';
  static const safetyIncidentCreate = 'safety.incident.create';
  static const safetyCorrectiveActionManage = 'safety.corrective_action.manage';

  // Finance
  static const financeBudgetView = 'finance.budget.view';
  static const financeBudgetUpdate = 'finance.budget.update';
  static const financeInvoiceCreate = 'finance.invoice.create';
  static const financeInvoiceReview = 'finance.invoice.review';
  static const financeInvoiceApprove = 'finance.invoice.approve';
  static const financePaymentInitiate = 'finance.payment.initiate';
  static const financePaymentApprove = 'finance.payment.approve';

  // Reports
  static const reportView = 'report.view';
  static const reportExport = 'report.export';

  // Audit
  static const auditLogView = 'audit_log.view';
  static const auditLogExport = 'audit_log.export';

  // Organization
  static const organizationSettingsManage = 'organization.settings.manage';
  static const organizationMemberManage = 'organization.member.manage';
  static const organizationRoleManage = 'organization.role.manage';
}

class RbacContext {
  const RbacContext({
    this.organizationId,
    this.organizationRoleId = '',
    this.ZoneId,
    this.ZoneRoleId,
    this.currentUserId,
    this.explicitPermissions = const {},
    this.approvalLimitInr,
  });

  final String? organizationId;
  final String organizationRoleId;
  final String? ZoneId;
  final String? ZoneRoleId;
  final String? currentUserId;
  final Set<String> explicitPermissions;
  final double? approvalLimitInr;

  String get effectiveRoleId {
    final p = ZoneRoleId?.trim() ?? '';
    if (p.isNotEmpty) return _normalizeRole(p);
    return _normalizeRole(organizationRoleId);
  }

  Set<String> get effectivePermissions {
    if (explicitPermissions.isNotEmpty) return explicitPermissions;
    return permissionsForRole(effectiveRoleId);
  }

  bool can(String permission) {
    final perms = effectivePermissions;
    return perms.contains('*') || perms.contains(permission);
  }

  bool canAny(Iterable<String> permissions) => permissions.any(can);

  /// Maker-checker enforcement: requester cannot self-approve controlled records,
  /// and transaction amount must not exceed any configured approval limit.
  bool canApproveTransaction({
    required String permission,
    String? createdByUserId,
    double? amount,
  }) {
    if (!can(permission)) return false;
    final me = currentUserId?.trim() ?? '';
    final creator = createdByUserId?.trim() ?? '';
    if (me.isNotEmpty && creator.isNotEmpty && me == creator) {
      return false;
    }
    if (approvalLimitInr != null && amount != null && amount > approvalLimitInr!) {
      return false;
    }
    return true;
  }

  static String _normalizeRole(String raw) {
    final r = raw.trim().toLowerCase().replaceAll(RegExp(r'[\s/\-]+'), '_');
    return switch (r) {
      'super_admin' || 'platform_super_admin' => 'platform_super_admin',
      'org_owner' || 'organization_owner' || 'owner' => 'organization_owner',
      'org_admin' || 'organization_admin' || 'admin' => 'organization_admin',
      'promoter' || 'developer' || 'promoter_developer' => 'promoter_developer',
      'Zone_manager' || 'main_engineer_Zone_manager' => 'Zone_manager',
      'architect' || 'design_engineer' || 'architect_design_engineer' => 'architect_design_engineer',
      'site_engineer' || 'civil_site_engineer' || 'civil_engineer' => 'civil_site_engineer',
      'site_supervisor' || 'site_manager' => 'site_supervisor',
      'procurement_manager' || 'store_manager' => 'procurement_manager',
      'finance_manager' || 'finance_admin' => 'finance_manager',
      'qaqc_engineer' || 'qa_qc_engineer' => 'qaqc_engineer',
      'safety_officer' => 'safety_officer',
      'contractor' || 'subcontractor' => 'contractor',
      'auditor' || 'client' || 'auditor_client' => 'auditor_client',
      'worker' => 'worker',
      _ => r,
    };
  }

  static Set<String> permissionsForRole(String rawRoleId) {
    final role = _normalizeRole(rawRoleId);
    return _rolePermissions[role] ?? const {};
  }

  static const Set<String> _allPermissions = {
    AppPermission.ZoneView,
    AppPermission.ZoneCreate,
    AppPermission.ZoneUpdate,
    AppPermission.ZoneArchive,
    AppPermission.ZoneSettingsManage,
    AppPermission.membershipView,
    AppPermission.membershipInvite,
    AppPermission.membershipAssignRole,
    AppPermission.membershipRemove,
    AppPermission.designView,
    AppPermission.designUpload,
    AppPermission.designRevise,
    AppPermission.designReview,
    AppPermission.designApprove,
    AppPermission.designDownload,
    AppPermission.boqView,
    AppPermission.boqCreate,
    AppPermission.boqUpdate,
    AppPermission.boqSubmit,
    AppPermission.boqApprove,
    AppPermission.scheduleView,
    AppPermission.scheduleCreate,
    AppPermission.scheduleUpdate,
    AppPermission.scheduleBaselineApprove,
    AppPermission.procurementRequestCreate,
    AppPermission.procurementRequestReview,
    AppPermission.procurementPoCreate,
    AppPermission.procurementPoApprove,
    AppPermission.procurementVendorManage,
    AppPermission.labourView,
    AppPermission.labourAttendanceMark,
    AppPermission.labourAttendanceReview,
    AppPermission.labourWorkerManage,
    AppPermission.executionView,
    AppPermission.executionDailyReportCreate,
    AppPermission.executionMeasurementCreate,
    AppPermission.executionProgressUpdate,
    AppPermission.qaqcInspectionCreate,
    AppPermission.qaqcInspectionReview,
    AppPermission.qaqcInspectionApprove,
    AppPermission.qaqcDefectManage,
    AppPermission.safetyView,
    AppPermission.safetyInspectionCreate,
    AppPermission.safetyIncidentCreate,
    AppPermission.safetyCorrectiveActionManage,
    AppPermission.financeBudgetView,
    AppPermission.financeBudgetUpdate,
    AppPermission.financeInvoiceCreate,
    AppPermission.financeInvoiceReview,
    AppPermission.financeInvoiceApprove,
    AppPermission.financePaymentInitiate,
    AppPermission.financePaymentApprove,
    AppPermission.reportView,
    AppPermission.reportExport,
    AppPermission.auditLogView,
    AppPermission.auditLogExport,
    AppPermission.organizationSettingsManage,
    AppPermission.organizationMemberManage,
    AppPermission.organizationRoleManage,
  };

  static final Map<String, Set<String>> _rolePermissions = {
    'platform_super_admin': _allPermissions,
    'organization_owner': _allPermissions,
    'organization_admin': _allPermissions,
    'promoter_developer': {
      AppPermission.ZoneView,
      AppPermission.designView,
      AppPermission.designDownload,
      AppPermission.boqView,
      AppPermission.scheduleView,
      AppPermission.executionView,
      AppPermission.financeBudgetView,
      AppPermission.reportView,
      AppPermission.reportExport,
      AppPermission.auditLogView,
    },
    'Zone_manager': {
      AppPermission.ZoneView,
      AppPermission.ZoneUpdate,
      AppPermission.membershipView,
      AppPermission.designView,
      AppPermission.designReview,
      AppPermission.designApprove,
      AppPermission.designDownload,
      AppPermission.boqView,
      AppPermission.boqCreate,
      AppPermission.boqUpdate,
      AppPermission.boqSubmit,
      AppPermission.boqApprove,
      AppPermission.scheduleView,
      AppPermission.scheduleCreate,
      AppPermission.scheduleUpdate,
      AppPermission.scheduleBaselineApprove,
      AppPermission.procurementRequestCreate,
      AppPermission.procurementRequestReview,
      AppPermission.procurementPoCreate,
      AppPermission.labourView,
      AppPermission.labourAttendanceReview,
      AppPermission.executionView,
      AppPermission.executionDailyReportCreate,
      AppPermission.executionMeasurementCreate,
      AppPermission.executionProgressUpdate,
      AppPermission.qaqcInspectionReview,
      AppPermission.qaqcInspectionApprove,
      AppPermission.safetyView,
      AppPermission.reportView,
      AppPermission.reportExport,
    },
    'architect_design_engineer': {
      AppPermission.ZoneView,
      AppPermission.designView,
      AppPermission.designUpload,
      AppPermission.designRevise,
      AppPermission.designReview,
      AppPermission.designDownload,
      AppPermission.boqView,
      AppPermission.scheduleView,
      AppPermission.reportView,
    },
    'civil_site_engineer': {
      AppPermission.ZoneView,
      AppPermission.designView,
      AppPermission.designDownload,
      AppPermission.boqView,
      AppPermission.scheduleView,
      AppPermission.procurementRequestCreate,
      AppPermission.labourView,
      AppPermission.labourAttendanceMark,
      AppPermission.executionView,
      AppPermission.executionDailyReportCreate,
      AppPermission.executionMeasurementCreate,
      AppPermission.executionProgressUpdate,
      AppPermission.qaqcInspectionCreate,
      AppPermission.safetyView,
      AppPermission.safetyIncidentCreate,
      AppPermission.reportView,
    },
    'site_supervisor': {
      AppPermission.ZoneView,
      AppPermission.designView,
      AppPermission.scheduleView,
      AppPermission.procurementRequestCreate,
      AppPermission.labourView,
      AppPermission.labourAttendanceMark,
      AppPermission.executionView,
      AppPermission.executionDailyReportCreate,
      AppPermission.executionProgressUpdate,
      AppPermission.safetyView,
      AppPermission.safetyIncidentCreate,
    },
    'procurement_manager': {
      AppPermission.ZoneView,
      AppPermission.boqView,
      AppPermission.procurementRequestCreate,
      AppPermission.procurementRequestReview,
      AppPermission.procurementPoCreate,
      AppPermission.procurementPoApprove,
      AppPermission.procurementVendorManage,
      AppPermission.reportView,
      AppPermission.reportExport,
    },
    'finance_manager': {
      AppPermission.ZoneView,
      AppPermission.boqView,
      AppPermission.procurementRequestReview,
      AppPermission.procurementPoApprove,
      AppPermission.financeBudgetView,
      AppPermission.financeBudgetUpdate,
      AppPermission.financeInvoiceCreate,
      AppPermission.financeInvoiceReview,
      AppPermission.financeInvoiceApprove,
      AppPermission.financePaymentInitiate,
      AppPermission.financePaymentApprove,
      AppPermission.reportView,
      AppPermission.reportExport,
      AppPermission.auditLogView,
    },
    'qaqc_engineer': {
      AppPermission.ZoneView,
      AppPermission.designView,
      AppPermission.boqView,
      AppPermission.executionView,
      AppPermission.qaqcInspectionCreate,
      AppPermission.qaqcInspectionReview,
      AppPermission.qaqcInspectionApprove,
      AppPermission.qaqcDefectManage,
      AppPermission.reportView,
    },
    'safety_officer': {
      AppPermission.ZoneView,
      AppPermission.executionView,
      AppPermission.safetyView,
      AppPermission.safetyInspectionCreate,
      AppPermission.safetyIncidentCreate,
      AppPermission.safetyCorrectiveActionManage,
      AppPermission.reportView,
    },
    'contractor': {
      AppPermission.ZoneView,
      AppPermission.designView,
      AppPermission.scheduleView,
      AppPermission.executionView,
      AppPermission.executionProgressUpdate,
      AppPermission.financeInvoiceCreate,
    },
    'auditor_client': {
      AppPermission.ZoneView,
      AppPermission.designView,
      AppPermission.boqView,
      AppPermission.scheduleView,
      AppPermission.executionView,
      AppPermission.financeBudgetView,
      AppPermission.reportView,
      AppPermission.auditLogView,
    },
    'worker': {
      AppPermission.ZoneView,
      AppPermission.labourView,
      AppPermission.safetyView,
    },
  };
}
