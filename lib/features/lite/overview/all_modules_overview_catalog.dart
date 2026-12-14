import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/app_state.dart';
import '../lite_modules.dart';
import '../lite_persona.dart';

enum ModuleAuditStatus {
  workingYes,
  workingNo,
  partiallyWorking,
  blocked,
  notTested,
}

extension ModuleAuditStatusUi on ModuleAuditStatus {
  String get label => switch (this) {
    ModuleAuditStatus.workingYes => 'WORKING — YES',
    ModuleAuditStatus.workingNo => 'WORKING — NO',
    ModuleAuditStatus.partiallyWorking => 'PARTIALLY WORKING',
    ModuleAuditStatus.blocked => 'BLOCKED',
    ModuleAuditStatus.notTested => 'NOT TESTED',
  };

  Color get color => switch (this) {
    ModuleAuditStatus.workingYes => AppColors.success,
    ModuleAuditStatus.workingNo => AppColors.danger,
    ModuleAuditStatus.partiallyWorking => AppColors.warning,
    ModuleAuditStatus.blocked => AppColors.danger,
    ModuleAuditStatus.notTested => AppColors.textMuted,
  };
}

class LiteModuleOverviewSpec {
  const LiteModuleOverviewSpec({
    required this.id,
    this.module,
    required this.name,
    required this.description,
    required this.subScreens,
    required this.processSteps,
    required this.checklistItems,
    required this.manualCheckCategory,
    required this.defaultStatus,
    this.blockerNote,
    this.isFinancial = false,
  });

  final String id;
  final LiteModule? module;
  final String name;
  final String description;
  final List<String> subScreens;
  final List<String> processSteps;
  final List<String> checklistItems;
  final String manualCheckCategory;
  final ModuleAuditStatus defaultStatus;
  final String? blockerNote;
  final bool isFinancial;
}

class AllModulesOverviewCatalog {
  AllModulesOverviewCatalog._();

  static const List<LiteModuleOverviewSpec> specs = [
    LiteModuleOverviewSpec(
      id: 'overview_manual_check',
      module: LiteModule.overview,
      name: 'Overview & Manual Check',
      description: 'Organization workspace summary, module status, AI plan availability, and manual site verification.',
      subScreens: [
        'LiteOverviewScreen',
        'LiteOrgAdminDashboard',
        'ManualCheckScreen',
      ],
      processSteps: [
        'Load Organization Summary',
        'Inspect All Modules Status',
        'Select Zone & Site',
        'Run Manual Verification',
        'Record Inspection Result',
      ],
      checklistItems: [
        'Organization summary reflects live API/AppState counts',
        'Manual Check requires observations & corrective action on Fail',
        'AI Availability clearly shows lite_500 (0 AI credits, disabled)',
      ],
      manualCheckCategory: 'Quality Control (QA/QC)',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Live server persistence not verified without org credentials.',
    ),
    LiteModuleOverviewSpec(
      id: 'projects_zones',
      module: LiteModule.projects,
      name: 'Zones (Projects)',
      description: 'Create, edit, search, and manage construction zones and associated sites.',
      subScreens: [
        'LiteProjectsSitesScreen',
        'New Zone Screen',
        'Zone Details',
        'Manage Zone & Team',
      ],
      processSteps: [
        'Create Zone',
        'Set Dates & Value',
        'Add Sites',
        'Assign Team',
        'Monitor Progress',
      ],
      checklistItems: [
        'Create Zone saves to backend via AppState.addProject',
        'Edit Zone updates name, dates, and status',
        'Search and status filters return accurate zones',
      ],
      manualCheckCategory: 'Structural / RCC',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Live backend round-trip requires authorized org membership.',
    ),
    LiteModuleOverviewSpec(
      id: 'sites',
      module: LiteModule.sites,
      name: 'Sites',
      description: 'Site directory, zone association, site console navigation, and site creation.',
      subScreens: ['LiteProjectsSitesScreen', 'SitesScreen', 'Add Site Screen'],
      processSteps: [
        'Select Zone',
        'Create Site',
        'Open Site Console',
        'Track Daily Operations',
      ],
      checklistItems: [
        'Sites link to valid parent Zone IDs',
        'Add Site enforces projectCreate/projectUpdate permissions',
        'Site details display active workers & last updated date',
      ],
      manualCheckCategory: 'Site Safety & HSE',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote: 'SiteItem model omits startDate/endDate fields.',
    ),
    LiteModuleOverviewSpec(
      id: 'team_roles',
      module: LiteModule.team,
      name: 'Team & Roles',
      description: 'Organization member roster, role mapping, and email invitations (pending/accepted/revoked).',
      subScreens: [
        'LiteTeamRolesScreen',
        'UsersScreen',
        'Member Details Sheet',
      ],
      processSteps: [
        'Inspect Active Members',
        'Enter Work Email & Role',
        'Assign Optional Zone',
        'Send / Resend / Revoke Invitation',
      ],
      checklistItems: [
        'Duplicate member & duplicate pending invite checks block re-invite',
        'Role resolution maps project_manager accurately',
        'Resend and Revoke update invitation state via API',
      ],
      manualCheckCategory: 'Quality Control (QA/QC)',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote: 'Role updates for existing members remain web-console only.',
    ),
    LiteModuleOverviewSpec(
      id: 'drawings',
      module: LiteModule.drawings,
      name: 'Drawings Vault',
      description: 'Drawing upload, revision history, preview/download, and superseded execution warnings.',
      subScreens: [
        'LiteDrawingsScreen',
        'Revision Panel',
        'DrawingViewerSheet',
      ],
      processSteps: [
        'Upload Initial Drawing (R0)',
        'Review / Preview File',
        'Upload New Revision (R1+)',
        'Mark Older Version Superseded',
      ],
      checklistItems: [
        'Superseded drawings show SUPERSEDED — DO NOT USE FOR EXECUTION',
        'Preview sheet displays superseded banner & revision chips',
        'Download & Delete enforce designUpload permission',
      ],
      manualCheckCategory: 'Drawings & Revisions',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Live file upload/download requires active Supabase/API session.',
    ),
    LiteModuleOverviewSpec(
      id: 'daily_logs',
      module: LiteModule.dailyLogs,
      name: 'Daily Operations (Logs)',
      description: 'Daily site logs, live-camera GPS photo evidence, embedded 14-trade headcount, and cement register.',
      subScreens: [
        'LiteDailyLogScreen',
        'Live Photo Capture',
        'Headcount & Cement',
      ],
      processSteps: [
        'Select Site',
        'Review Daily Log',
        'Capture Live GPS Photo',
        'Save 14-Trade Headcount & Cement',
      ],
      checklistItems: [
        'Design Team sees read-only mode without capture actions',
        'Cement closing balance prevents negative stock',
        'Offline queue syncs on reconnect (non-web)',
      ],
      manualCheckCategory: 'Material Quality',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Daily log activity notes are read-only; no manual text log form.',
    ),
    LiteModuleOverviewSpec(
      id: 'headcount',
      module: LiteModule.headcount,
      name: 'Daily Headcount (14 Trades)',
      description: 'Site Engineer 14-trade labour headcount entry with offline outbox sync.',
      subScreens: ['LiteHeadcountScreen'],
      processSteps: [
        'Select Site',
        'Enter 14 Trade Counts',
        'Validate Non-Negative Integers',
        'Save / Queue Offline Sync',
      ],
      checklistItems: [
        'All 14 trades are validated as non-negative integers',
        'Switching sites resets stale trade counts before load',
        'Offline saves flush cleanly when online',
      ],
      manualCheckCategory: 'Site Safety & HSE',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote: 'Exposed in Site Engineer persona catalog.',
    ),
    LiteModuleOverviewSpec(
      id: 'cement_register',
      module: LiteModule.cementRegister,
      name: 'Cement Register',
      description: 'Opening, received, used, and closing cement bag register with non-negative validation.',
      subScreens: ['LiteCementScreen'],
      processSteps: [
        'Select Site',
        'Enter Opening / Received / Used',
        'Verify Closing >= 0',
        'Save / Queue Offline Sync',
      ],
      checklistItems: [
        'Closing = Opening + Received - Used',
        'Negative closing balance blocks submission',
        'Offline draft preserves clientEventId',
      ],
      manualCheckCategory: 'Material Quality',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote: 'Exposed in Site Engineer persona catalog.',
    ),
    LiteModuleOverviewSpec(
      id: 'weekly_reports',
      module: LiteModule.weeklyReports,
      name: 'Weekly Reports',
      description: 'Monday–Sunday weekly reporting dashboard, 10-step wizard, draft/submit, and acknowledgement.',
      subScreens: [
        'LiteWeeklyReportsScreen',
        'WeeklyReportWizardScreen',
        'Reporting Workflow Hub',
      ],
      processSteps: [
        'Select Zone, Site & Week (Mon–Sun)',
        'Load Daily Logs & Cement',
        'Attach Photos / Documents',
        'Save Draft → Submit → Acknowledge',
      ],
      checklistItems: [
        'Mon–Sun boundary validates properly',
        'Draft saves locally and to backend with clientEventId',
        'Submit & Acknowledge enforce role permissions',
      ],
      manualCheckCategory: 'Quality Control (QA/QC)',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Weekly report screen lacks standalone PDF/CSV export button.',
    ),
    LiteModuleOverviewSpec(
      id: 'fourteen_day_report',
      name: '14 Days Report',
      description: 'Strict 14-calendar-day progress, material, labour, quality/safety, and PDF/CSV export.',
      subScreens: ['FourteenDayReportScreen', 'ReportPreviewSheet'],
      processSteps: [
        'Select Zone, Site & Start Date',
        'Auto-Compute 14-Day Window (Start..Start+13)',
        'Aggregate Backend Logs & Cement',
        'Preview / Export PDF & CSV → Submit',
      ],
      checklistItems: [
        'Period strictly covers 14 calendar days (no 15-day off-by-one)',
        'Cement & headcount aggregate real backend shapes',
        'PDF & CSV export respect canExport permission',
      ],
      manualCheckCategory: 'Quality Control (QA/QC)',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Requires live backend verification for aggregated period totals.',
    ),
    LiteModuleOverviewSpec(
      id: 'monthly_report',
      name: 'Monthly Report',
      description: 'Calendar-month report (28/29/30/31 days), previous-month comparison, and PDF/CSV export.',
      subScreens: ['MonthlyReportScreen', 'ReportPreviewSheet'],
      processSteps: [
        'Select Zone, Site, Month & Year',
        'Aggregate Month Records',
        'Compare Previous Month (if available)',
        'Preview / Export PDF & CSV → Submit',
      ],
      checklistItems: [
        'Leap years and 28/29/30/31-day boundaries are accurate',
        'Comparison shows unavailable state when prior data is missing',
        'Submit persists reportType=monthly',
      ],
      manualCheckCategory: 'Quality Control (QA/QC)',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Requires live backend verification for historical comparison.',
    ),
    LiteModuleOverviewSpec(
      id: 'enterprise_report',
      name: 'Enterprise Report',
      description: 'Cross-zone consolidated reporting across Weekly, 14-Day, Monthly, and Custom periods.',
      subScreens: ['EnterpriseReportScreen', 'ReportPreviewSheet'],
      processSteps: [
        'Select Frequency (Weekly/14d/Monthly/Custom)',
        'Filter by Zone, Site, Category & Status',
        'Consolidate Multi-Project Metrics',
        'Preview & Export PDF / CSV',
      ],
      checklistItems: [
        'Blocked for Design Team & Site Engineer roles',
        'Category/status filters scope consolidated view accurately',
        'PDF & CSV exports render without overflow',
      ],
      manualCheckCategory: 'Quality Control (QA/QC)',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Multi-project scan is capped at 12 zones / 6 sites per zone.',
    ),
    LiteModuleOverviewSpec(
      id: 'trade_bills',
      module: LiteModule.tradeBills,
      name: 'Trade Bills',
      description: 'Trade bill creation with qty×rate calculation, photo/PDF evidence, signature capture, and site approval.',
      subScreens: [
        'LiteTradeBillsScreen',
        'NewTradeBillWithEvidenceScreen',
        'SiteApprovalQueueScreen',
        'SiteApprovalDetailScreen',
      ],
      processSteps: [
        'Create Draft / Enter Qty & Rate',
        'Attach Bill Photo/PDF & Sign',
        'Submit for Accounts Review',
        'Checklist Verify → Approve / Reject → Settle UTR',
      ],
      checklistItems: [
        'Design Team & Site Engineer are blocked from Trade Bills',
        'Self-approval is blocked on both queue and detail views',
        'Subtotal = Qty × Rate, Total = Subtotal + Tax',
      ],
      manualCheckCategory: 'Other Manual Check',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote: 'Live bill upload/approval transitions need production session verification.',
      isFinancial: true,
    ),
    LiteModuleOverviewSpec(
      id: 'purchase_management',
      module: LiteModule.purchaseManagement,
      name: 'Purchase Management',
      description: 'Purchase records, PO integration (with 403 MODULE_DISABLED handling), and status workflow.',
      subScreens: [
        'LitePurchaseScreen',
        'LitePurchaseDetailScreen',
        'LitePurchaseWeeklyReportScreen',
        'LitePurchaseMonthlyReportScreen',
      ],
      processSteps: [
        'Load Trade Bills & Purchase Orders',
        'Create Purchase Record',
        'Submit / Approve / Reject / Settle',
        'Inspect Weekly & Monthly Spend Reports',
      ],
      checklistItems: [
        'Handles 403 MODULE_DISABLED gracefully with banner',
        'Enforces finance roles on create & status transitions',
        'Weekly & Monthly sub-reports auto-load projects if empty',
      ],
      manualCheckCategory: 'Material Quality',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote: 'Purchase Orders endpoint returns 403 MODULE_DISABLED on lite_500 orgs.',
      isFinancial: true,
    ),
    LiteModuleOverviewSpec(
      id: 'storage_management',
      module: LiteModule.storageManagement,
      name: 'Storage Management',
      description: 'Digital file storage quota + Material inventory stock with weekly and monthly storage reports.',
      subScreens: [
        'LiteStorageScreen (Files & Inventory)',
        'LiteStorageWeeklyReportScreen',
        'LiteStorageMonthlyReportScreen',
      ],
      processSteps: [
        'Inspect Storage Quota & Files',
        'Filter by Zone / Category / Sort',
        'Upload Validated File (PDF/Image)',
        'Inspect Material Closing Stock & Reports',
      ],
      checklistItems: [
        'File upload validates available quota & file bytes',
        'Tapping stored file opens preview/URL',
        'Weekly & Monthly storage reports note historical snapshot limits',
      ],
      manualCheckCategory: 'Material Quality',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote: 'Historical deleted/opening storage metrics await backend storage_events.',
    ),
    LiteModuleOverviewSpec(
      id: 'compliance',
      name: 'Compliance (Integrated)',
      description: 'Safety & QA/QC compliance integrated into Manual Check, 14-Day/Monthly Reports, and Audit Logs.',
      subScreens: ['ManualCheckScreen', '14-Day & Monthly Compliance Summary'],
      processSteps: [
        'Open Manual Check or Period Report',
        'Inspect Safety & Quality Criteria',
        'Log Non-Conformance & Corrective Action',
        'Include in Compliance Summary',
      ],
      checklistItems: [
        'Fail result enforces mandatory Corrective Action',
        'Compliance summary exports cleanly in 14-Day & Monthly reports',
      ],
      manualCheckCategory: 'Site Safety & HSE',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote: 'No standalone Lite Compliance screen; integrated into Manual Check & Reports.',
    ),
    LiteModuleOverviewSpec(
      id: 'learning',
      module: LiteModule.learning,
      name: 'Learning',
      description: 'Construction engineering guides, 15-section lessons, daily checklists, quizzes, and local bookmarks.',
      subScreens: [
        'LiteLearningScreen',
        'ConstructionLearningHubScreen',
        'ConstructionLessonDetailScreen',
        'DailySiteChecklistScreen',
      ],
      processSteps: [
        'Browse Categories / Search Lessons',
        'Inspect Standard Measurements & Steps',
        'Complete Checklist & Quiz',
        'Mark Lesson Completed',
      ],
      checklistItems: [
        'All categories and lessons open detail views',
        'Bookmarks & completion persist via SharedPreferences',
        'NCR failed-item dialog validates required fields',
      ],
      manualCheckCategory: 'Quality Control (QA/QC)',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote: 'Lesson checklist completion & NCR notes are stored in memory/local prefs.',
    ),
    LiteModuleOverviewSpec(
      id: 'calculators',
      module: LiteModule.calculators,
      name: 'Civil Calculators',
      description: 'Six Indian civil engineering calculators (Length, Area dropdown, Volume, Concrete, Steel/Weight, Unit Converter).',
      subScreens: [
        'LiteCalculatorsScreen',
        'Length / Area / Volume / Concrete / Weight / Converter Screens',
      ],
      processSteps: [
        'Choose Calculator Tile',
        'Select Shape / Unit / Method',
        'Enter Validated Dimensions',
        'Calculate & Inspect Formula Breakdown',
      ],
      checklistItems: [
        'All 6 calculator tiles open dedicated screens',
        'Area Calculator groups Basic & Land shapes in single dropdown',
        'Invalid/zero/negative inputs show clear validation errors',
      ],
      manualCheckCategory: 'Quantity / Measurement Check',
      defaultStatus: ModuleAuditStatus.workingYes,
    ),
    LiteModuleOverviewSpec(
      id: 'notifications',
      module: LiteModule.notifications,
      name: 'Notifications',
      description: 'Organization notification feed with finance filtering and mark-as-read actions.',
      subScreens: ['LiteNotificationsScreen'],
      processSteps: [
        'Fetch Notifications (GET /notifications)',
        'Filter Financial Alerts by Role',
        'Mark Individual / All Read (PUT /notifications)',
      ],
      checklistItems: [
        'Non-finance roles never see bill/payment notifications',
        'Mark as read persists via LiteApi.updateNotifications',
      ],
      manualCheckCategory: 'Other Manual Check',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Requires live session to verify backend mark-read acknowledgement.',
    ),
    LiteModuleOverviewSpec(
      id: 'profile_settings_plan',
      module: LiteModule.settings,
      name: 'Profile, Plan & Settings',
      description: 'IRIS Lite lite_500 plan summary, billing portal link, language settings, and sign out.',
      subScreens: [
        'LitePlanBillingScreen',
        'ProfileScreen',
        'TermsConditionsScreen',
      ],
      processSteps: [
        'View Plan & Usage Limits',
        'Update Language / Inspect Role Details',
        'Open Web Billing Portal or Sign Out',
      ],
      checklistItems: [
        'Org Admin views lite_500 limits & billing portal link',
        'Language toggle switches English / Tamil cleanly',
        'Sign Out clears session properly',
      ],
      manualCheckCategory: 'Other Manual Check',
      defaultStatus: ModuleAuditStatus.partiallyWorking,
      blockerNote:
          'Notification preferences sheet is local-only (not backed by API).',
    ),
    LiteModuleOverviewSpec(
      id: 'ask_iris_ai',
      name: 'Ask IRIS / AI',
      description: 'AI assistant disabled on IRIS Lite (lite_500, 0 AI credits, 403 AI_DISABLED_ON_PLAN).',
      subScreens: ['AskIrisScreen (Blocked Notice)'],
      processSteps: [
        'Check Plan AI Credits (0)',
        'Block AI Chat on Lite Personas',
        'Map 403 AI_DISABLED_ON_PLAN cleanly',
      ],
      checklistItems: [
        'LitePersona.showAi == false across all 5 Lite roles',
        'AskIrisScreen shows lite_500 / 0 credits / 403 AI_DISABLED_ON_PLAN',
      ],
      manualCheckCategory: 'Other Manual Check',
      defaultStatus: ModuleAuditStatus.blocked,
      blockerNote: 'Intentionally disabled on lite_500 plan (0 AI credits, 403 AI_DISABLED_ON_PLAN).',
    ),
  ];

  static List<LiteModuleOverviewSpec> specsForPersona(LitePersona persona) {
    return specs.where((s) {
      if (s.isFinancial && !persona.canAccessFinance) return false;
      if (s.module != null && !LiteModuleCatalog.allows(persona, s.module!)) {
        // Keep sub-workflows/overview visible if allowed; for LiteModules respect catalog
        return false;
      }
      return true;
    }).toList();
  }

  /// Live pending count from [AppState] / overview map when available.
  static int? pendingCountFor(
    String specId,
    AppState state,
    Map<String, dynamic> overview,
  ) {
    switch (specId) {
      case 'trade_bills':
        final raw =
            overview['pending_trade_bills'] ??
            overview['trade_bills_pending'] ??
            overview['pending_bills'];
        if (raw is int) return raw;
        if (raw is num) return raw.toInt();
        return int.tryParse('${raw ?? ''}');
      case 'team_roles':
        return state.invitations
            .where((i) => i.status.toUpperCase() == 'PENDING')
            .length;
      case 'drawings':
        return state.documents
            .where((d) => d.status.toLowerCase().contains('superseded'))
            .length;
      case 'overview_manual_check':
        return state.activities
            .where((a) => a.status.toLowerCase() != 'completed')
            .length;
      default:
        return null;
    }
  }
}
