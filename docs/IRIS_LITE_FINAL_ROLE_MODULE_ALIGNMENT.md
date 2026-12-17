# IRIS Lite — Final Role-Wise Module Alignment Report

**Date:** 2026-12-17  
**Web Reference:** `C:\Users\ADMIN\Downloads\HireIris-AI-main (1)\HireIris-AI-main\apps\web`  
**Flutter Workspace:** `c:\Users\ADMIN\Downloads\irisapp project\fudho_app`  
**Plan:** `lite_500` (₹500/mo, ₹5,000/yr, 0 AI credits, `aiEnabled = false`, `403 AI_DISABLED_ON_PLAN`)

---

## 1. Role-Wise Alignment Summary

| Role | Web Authorized Modules (`Navbar` base / w/ Adv. Fin.) | Flutter Visible Modules | Missing | Extra | Permission Match |
|---|---:|---:|---:|---:|---|
| **Organisation Admin** (`organization_owner`, `organization_admin`) | **7** base / **11** w/ adv. finance | **18** (`lite_modules.dart:105-125`) | 0 | Lite mobile modules (`Learning`, `Calculators`, `Purchase/Storage Weekly & Monthly`) | **PASS** (Client; Live API/DB **BLOCKED**) |
| **Design Team** (`architect_design_engineer`) | **6** | **12** (`lite_modules.dart:126-140`) | 0 | Lite mobile modules (`Learning`, `Calculators`, `Storage*`) | **PASS** (Finance & Trade Bills blocked) |
| **Project Manager** (`project_manager`, `main_engineer_project_manager`) | **6** base / **9** w/ adv. finance | **14** default / up to **18** w/ `finance*` | 0 | Lite mobile modules (`Learning`, `Calculators`, `Storage*`) | **PASS** (Granular `financeBudgetView` vs `financeInvoice*` gating) |
| **Accounts Manager** (`finance_manager`) | **5** base / **9** w/ adv. finance | **11** (`lite_modules.dart:162-175`, now includes `team`) | **0** (`GAP-001` fixed) | Lite mobile modules (`Purchase Weekly/Monthly`, `Weekly Reports`) | **PASS** (`Team` view-only; no invite/admin permissions) |
| **Site Engineer** (`civil_site_engineer`) | Mobile-only (`0` on Web; `WEB_ACCESS_BLOCKED`) | **16** mobile-only (`lite_modules.dart:176-194`) | 0 | Mobile field modules (`Site Checks`, `14-Trade Headcount`, `Cement Register`, `Daily Summary`, `Learning`, `Calculators`, `Storage*`) | **PASS** (Web blocked; finance stripped) |

---

## 2. Implemented Alignments & Fixes

1. **`GAP-001` Fixed — Accounts Manager `Team` Module (`lib/features/lite/lite_modules.dart:162-175`):**
   - Verified in Web `apps/web/components/Navbar.tsx:220` that `finance_manager` sees `/team` (`isFieldOnly = false`) while `apps/web/app/team/page.tsx:83-85` and `canonical-permissions.ts:223-248` restrict invite/manage actions (`project.members.manage` absent).
   - Added `LiteModule.team` to `LiteModuleCatalog.modulesFor(LitePersona.accountsManager)`.
   - Verified in `RbacContext.permissionsForRole('finance_manager')` (`lib/core/auth/rbac_permissions.dart:352-369`) that `finance_manager` has `AppPermission.membershipView` and does **not** have `membershipInvite`, `membershipAssignRole`, `membershipRemove`, or `organizationMemberManage`.

2. **Project Manager Granular Financial Permission Matrix:**
   - **Trade Bills (`LiteModule.tradeBills`):** Unlocked **only** by `AppPermission.financeInvoiceCreate`, `AppPermission.financeInvoiceReview`, or `AppPermission.financeInvoiceApprove` (no longer unlocked by `financeBudgetView` alone).
   - **Purchase Management & Reports (`purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`):** Unlocked **only** by `AppPermission.financeBudgetView`, `AppPermission.procurementRequestCreate`, `AppPermission.procurementRequestReview`, or `AppPermission.procurementPoCreate` (no longer unlocked by invoice-only permissions).
   - Enforced across `LiteModuleCatalog.authorizedModules` (`lite_modules.dart`), `LiteNavigator.open` (`lite_navigator.dart`), `LiteDashboardBaseState._quickActions` (`lite_dashboard_base.dart`), `LiteOverviewScreen` (`lite_overview_screen.dart`), `LiteTradeBillsScreen._load` (`lite_trade_bills_screen.dart`), and `LiteSidebarBuilder` (`lite_sidebar_drawer.dart`).

3. **Site Engineer Mobile-Only Verification:**
   - Web `apps/web/lib/auth/platform-access.ts:8-56` enforces `WEB_ACCESS_BLOCKED` unless `X-IRIS-Client: mobile` is present.
   - Flutter `LiteRoleHome` preserves `persona.mobileOnly && runningOnWeb` blocking on Flutter Web while keeping all 16 native mobile modules accessible.

---

## 3. Verification & Test Results

- **`flutter analyze` (7 modified files):** `No issues found! (ran in 7.3s)` (`task-24527`).
- **Passing Test Suites (`task-24527`):**
  - `test/lite_role_catalog_test.dart`: **4/4 passed** (including `GAP-001` & PM granular finance tests)
  - `test/lite_five_role_dashboards_test.dart`: **6/6 passed**
  - `test/lite_sidebar_permission_test.dart`: **6/6 passed**
  - `test/lite_org_admin_dashboard_test.dart`: **1/1 passed**
  - `test/lite_prompt3_security_offline_test.dart`: **4/4 passed**
- **Unrelated / Pre-existing Test Issues (Reported Separately):**
  - `test/lite_trade_bills_test.dart`: 3 passed, 4 failed on pre-existing UI text/widget expectations (`Submitted by PM · Awaiting Accounts`, `ListTile` inside `DecoratedBox`).
  - `test/rbac_permissions_test.dart`: Pre-existing `BUG-001` compile errors (`ZoneId`, `AppPermission.ZoneView`, `OrgMembership.ZoneRoles`).
- **Remaining Blockers:** Live backend API/DB persistence and physical Android/iOS device testing remain **BLOCKED** (no live role credentials or connected Android/iOS devices).

---

## 4. Modified Files
- `lib/features/lite/lite_modules.dart`
- `lib/features/lite/lite_navigator.dart`
- `lib/features/lite/lite_sidebar_drawer.dart`
- `lib/features/lite/dashboards/lite_dashboard_base.dart`
- `lib/features/lite/screens/lite_overview_screen.dart`
- `lib/features/lite/screens/lite_trade_bills_screen.dart`
- `test/lite_role_catalog_test.dart`
- `docs/IRIS_LITE_FINAL_ROLE_MODULE_ALIGNMENT.md`
