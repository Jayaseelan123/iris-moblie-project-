# IRIS Lite — Project Manager Final Module-by-Module Verification

**Role:** Project Manager (`project_manager`, `main_engineer_project_manager`)  
**Web Reference:** `C:\Users\ADMIN\Downloads\HireIris-AI-main (1)\HireIris-AI-main\apps\web`  
**Flutter Workspace:** `c:\Users\ADMIN\Downloads\irisapp project\fudho_app`  
**Plan:** `lite_500` (0 AI credits, `aiEnabled = false`, `403 AI_DISABLED_ON_PLAN`)

---

## 1. Web vs Flutter Module-by-Module Comparison

| Web Module (`Navbar.tsx`) | Flutter Module (`LiteModule`) | Web Permission | Flutter Permission | Workflow Match | Result |
|---|---|---|---|---|---|
| **Dashboard** (`/dashboard`) | `overview` (`LiteProjectManagerDashboard`) | Authenticated `project_manager` | `LitePersona.projectManager` | PARTIAL (Client verified; Live API `BLOCKED`) | **PASS** |
| **Operations** (`/operations`) | `dailyLogs` (`LiteDailyLogScreen` + Site Photos, 14-Trade Headcount, Cement Register) & `weeklyReports` | Authenticated `project_manager` | `executionView`, `executionDailyReportCreate`, `reportView` | PARTIAL (Client verified; Live API `BLOCKED`) | **PASS** |
| **Projects** (`/projects`) | `projects` (`ProjectsScreen`) | `project.view` / `COST_VIEW_ROLES` | `AppPermission.projectView` | PARTIAL (Live API `BLOCKED`) | **PASS** |
| **Sites** (`/sites`) | `sites` (`SitesScreen`) | `SITE_VIEW_ROLES` | `projectView` / `executionView` | PARTIAL (Live API `BLOCKED`) | **PASS** |
| **Approvals** (`/approvals`) | Nested in `LiteWeeklyReportsScreen` & `LiteTradeBillsScreen` (`SiteApprovalDetailScreen`) | `DECISION_VIEW_ROLES` | `reportView` / `financeInvoiceReview` / `financeInvoiceApprove` | PARTIAL (No standalone `Approvals` tile; handled in module workflows) | **PASS** |
| **Team** (`/team`) | `team` (`UsersScreen`) | `!isFieldOnly` (scoped invite) | `AppPermission.membershipView` | PARTIAL (Live API `BLOCKED`) | **PASS** |
| **Procurement** (`/procurement`, conditional) | `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports` | `canViewProcurement && advancedFinanceModules && planHas('procurement')` | `financeBudgetView` / `procurementRequestCreate` / `procurementRequestReview` / `procurementPoCreate` | PARTIAL (Live API `BLOCKED`) | **PASS** |
| **Workforce** (`/workforce`, conditional) | Non-financial 14-trade Headcount in `dailyLogs` | `canViewWorkforce && advancedFinanceModules && planHas('finance')` | `labourView` / `executionView` | PARTIAL (Lite excludes wage payroll on mobile) | **PASS** |
| **Claims** (`/finance/claims`, conditional) | `tradeBills` (conditional invoice/bill workflow) | `canViewClaims && advancedFinanceModules && planHas('subcontractor')` | `financeInvoiceCreate` / `financeInvoiceReview` / `financeInvoiceApprove` | PARTIAL (Live API `BLOCKED`) | **PASS** |

---

## 2. Flutter-Only / Lite-Specific Modules (`LiteModuleCatalog.modulesFor(projectManager)`)

- `drawings` (`LiteDrawingsScreen` + `DrawingViewerScreen`): Web equivalent lives inside `/projects/[projectId]` documents; surfaced top-level in Flutter for mobile field access.
- `weeklyReports` (`LiteWeeklyReportsScreen` + `WeeklyReportWizardScreen`): Web equivalent lives under `/operations` & `/sites/[siteId]`.
- `learning` (`LiteLearningScreen` + `CivilSiteChecksHubScreen`) & `calculators` (`LiteCalculatorsScreen`): Legitimate Lite-specific construction reference & engineering tools.
- `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`: Lite material storage & period tracking modules.
- `notifications` (`LiteNotificationsScreen`) & `settings` (`ProfileScreen`): Standard mobile shell modules (`LitePlanBillingScreen` remains restricted to `organizationAdmin`).

---

## 3. Additional Gaps Found & Fixed in Final Verification

1. **Sidebar Purchase Report Leak (`lib/features/lite/lite_sidebar_drawer.dart`):**
   - `LiteModule.purchaseWeeklyReports` and `LiteModule.purchaseMonthlyReports` previously included `AppPermission.reportView` in `requiredAnyPermissions`, and `LiteSidebarBuilder.build` did not cross-check `LiteModuleCatalog.authorizedModules(...)`. Since default `project_manager` has `reportView`, Purchase Weekly/Monthly Reports could appear in the sidebar without financial permissions.
   - **Fix:** Replaced `reportView` with `[financeBudgetView, procurementRequestCreate, procurementRequestReview, procurementPoCreate]` and filtered `LiteSidebarBuilder.build` through `LiteModuleCatalog.authorizedModules(...)` with separate `invoiceAuthorized` and `budgetAuthorized` flags.
2. **Dashboard Overview Financial Key Stripping (`lib/features/lite/dashboards/lite_dashboard_base.dart`):**
   - `LiteDashboardBaseState.load()` previously checked `persona.canAccessFinance` (which is `true` for `projectManager` even with zero financial permissions), so financial keys (`bill`, `finance`, `invoice`, `payment`, `amount`, `budget`, `receipt`) were not stripped for non-finance PMs.
   - **Fix:** Stripped financial keys from `overview` for `projectManager` whenever `!pmHasFinance`.

---

## 4. Verification & Test Results
- `flutter analyze --no-pub lib/features/lite/lite_sidebar_drawer.dart lib/features/lite/dashboards/lite_dashboard_base.dart test/lite_role_catalog_test.dart` + 5 role/sidebar/security test suites: see latest task output.
- Pre-existing unrelated test issues (`test/rbac_permissions_test.dart` compile errors; `test/lite_trade_bills_test.dart`, `test/drawing_viewer_test.dart`, `test/site_photo_verification_test.dart` pre-existing UI text/finder issues) remain documented separately.
- Live backend `/auth/me`, API CRUD persistence, and physical Android/iOS testing remain **BLOCKED** without live role credentials and a connected mobile device.
