# IRIS Lite — Role-Based Web & Flutter Permission Alignment Report

**Date:** 2026-12-17  
**Web Reference:** `C:\Users\ADMIN\Downloads\HireIris-AI-main (1)\HireIris-AI-main\apps\web`  
**Flutter Workspace:** `c:\Users\ADMIN\Downloads\irisapp project\fudho_app`  
**Plan:** `lite_500` (₹500/mo, ₹5,000/yr, 0 AI credits, `aiEnabled = false`, `403 AI_DISABLED_ON_PLAN`)

---

## 1. Verified Five-Role Module Matrix

| Role | Web Authorized Modules (`Navbar` base / Adv. Fin.) | Flutter Authorized Modules (`LiteModuleCatalog`) | Match Status | Permission Issues |
|---|---|---|---|---|
| **Organisation Admin** (`organization_owner`, `organization_admin`) | 7 base / 11 w/ adv. finance (`Dashboard`, `Operations`, `Projects`, `Sites`, `Finance`, `Procurement`, `Workforce`, `Claims`, `Approvals`, `Team`, `Audit Logs`) + `/plan`, `/billing` | **18** (`overview`, `projects`, `sites`, `team`, `drawings`, `dailyLogs`, `weeklyReports`, `tradeBills`, `learning`, `calculators`, `notifications`, `settings` -> `LitePlanBillingScreen`, `purchaseManagement`, `storageManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `storageWeeklyReports`, `storageMonthlyReports`) | **MATCHED** (Client) | Live API/DB verification `BLOCKED` |
| **Design Team** (`architect_design_engineer`) | 6 (`Dashboard`, `Operations`, `Projects`, `Sites`, `Approvals`, `Team`) | **12** (`overview`, `projects`, `sites`, `drawings`, `dailyLogs` read-only, `learning`, `calculators`, `notifications`, `settings` -> `ProfileScreen`, `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`) | **MATCHED** (Finance blocked) | Live API/DB verification `BLOCKED` |
| **Project Manager** (`project_manager`, `main_engineer_project_manager`) | 6 base / 9 w/ adv. finance (`Dashboard`, `Operations`, `Projects`, `Sites`, `Procurement`, `Workforce`, `Claims`, `Approvals`, `Team`) | **14** default / up to **18** w/ granular `finance*` permissions | **MATCHED** (Granular gating enforced) | Live API/DB verification `BLOCKED` |
| **Accounts Manager** (`finance_manager`) | 5 base / 9 w/ adv. finance (`Dashboard`, `Operations`, `Projects`, `Sites`, `Finance`, `Procurement`, `Workforce`, `Claims`, `Team`) | **11** (`overview`, `projects`, `sites`, `team`, `weeklyReports`, `tradeBills`, `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `notifications`, `settings` -> `ProfileScreen`) | **MATCHED** (`GAP-001` fixed: `team` added as view-only) | Live API/DB verification `BLOCKED` |
| **Site Engineer** (`civil_site_engineer`) | `0` on Web (`WEB_ACCESS_BLOCKED` -> `/mobile-only`) | **16** native mobile-only (`overview`, `projects`, `sites`, `siteChecks`, `headcount`, `cementRegister`, `dailySummary`, `drawings`, `weeklyReports`, `learning`, `calculators`, `notifications`, `settings`, `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`) | **MATCHED** (Web blocked; finance stripped; `X-IRIS-Client: mobile` sent) | Live API/DB verification `BLOCKED` |

---

## 2. Permission Differences & Alignments Applied

1. **Accounts Manager `Team` (`GAP-001`):** Added `LiteModule.team` to `LitePersona.accountsManager` (`lib/features/lite/lite_modules.dart:162-175`), matching Web `Navbar.tsx:220`. `RbacContext.permissionsForRole('finance_manager')` (`lib/core/auth/rbac_permissions.dart:352-369`) grants `membershipView` without `membershipInvite` or `organizationMemberManage`.
2. **Project Manager Granular Financial Permissions:**
   - `LiteModule.tradeBills` requires `financeInvoiceCreate || financeInvoiceReview || financeInvoiceApprove` (no longer unlocked by `financeBudgetView`).
   - `LiteModule.purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports` require `financeBudgetView || procurementRequestCreate || procurementRequestReview || procurementPoCreate` (no longer unlocked by invoice-only flags).
3. **Direct Route & Screen Guards:**
   - `LiteNavigator.open` (`lib/features/lite/lite_navigator.dart`) blocks unauthorized modules and surfaces `IrisMessages.moduleUnavailable`.
   - `LiteTradeBillsScreen._load` (`lib/features/lite/screens/lite_trade_bills_screen.dart`) and all 3 Purchase screens (`LitePurchaseScreen`, `LitePurchaseWeeklyReportScreen`, `LitePurchaseMonthlyReportScreen` in `lib/features/lite/purchase_storage/lite_purchase_screens.dart`) enforce direct-screen persona and permission checks before calling APIs.
4. **Site Engineer Mobile-Only Rule:**
   - Web `apps/web/lib/auth/platform-access.ts:8-56` requires `X-IRIS-Client: mobile`.
   - Flutter sends `X-IRIS-Client: mobile` on native mobile (`lib/core/api/api_client.dart:179`, `lib/core/services/api_service.dart:106, 2235`) and blocks Flutter Web via `LiteRoleHome` (`persona.mobileOnly && runningOnWeb`).

---

## 3. Test & Verification Results

- `flutter analyze --no-pub lib/features/lite/purchase_storage/lite_purchase_screens.dart`: **PASS** (`No issues found! (ran in 7.0s)`).
- `flutter analyze` on `lite_modules.dart`, `lite_navigator.dart`, `lite_sidebar_drawer.dart`, `lite_dashboard_base.dart`, `lite_overview_screen.dart`, `lite_trade_bills_screen.dart`, `lite_role_catalog_test.dart`: **PASS** (`No issues found!`).
- **Role / Permission / Dashboard / Security Suites:** Executed in background task (see conversation output).
- **Pre-existing Unrelated Issues:**
  - `test/rbac_permissions_test.dart`: **FAIL (Compile Error)** (`ZoneId`, `AppPermission.ZoneView`, `OrgMembership.ZoneRoles`).
  - `test/lite_trade_bills_test.dart`: 4 pre-existing UI text/widget assertions failing.
- **Live End-to-End API / DB / Physical Device Tests:** **BLOCKED** (no live test accounts for the 5 roles and no connected Android/iOS devices).
