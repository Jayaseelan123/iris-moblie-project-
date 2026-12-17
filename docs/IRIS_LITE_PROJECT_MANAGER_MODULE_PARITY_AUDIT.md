# IRIS Lite — Project Manager Web & Mobile Module Parity Audit (Audit-Only)

**Product:** IRIS Lite (`lite_500`)  
**Role:** Project Manager (`project_manager`, `main_engineer_project_manager`)  
**Audit Date:** 2026-12-17  
**Mode:** **STRICT AUDIT ONLY — ZERO CODE CHANGES**

---

## Direct Answer
**No — IRIS Lite Project Manager does NOT see an identical 1:1 module list in Web and Flutter Mobile (`PARTIAL`).**  
Core operational areas (`Dashboard`/`Overview`, `Projects`, `Sites`, `Team`, `Operations`/`Daily Logs`) and financial/admin restrictions (`Finance` invoices restricted by default, `Plan/Billing` restricted to Org Admin, AI disabled on `lite_500`) align, while Web and Flutter differ in module granularity, Lite-specific mobile modules (`Learning`, `Calculators`, `Storage*`), and standalone `Approvals` / `Workforce` / `Claims` entries.

---

## 1. Web vs Flutter Module Comparison

| No. | IRIS Lite Web Module (`Navbar.tsx`) | Flutter Mobile Module (`LiteModule`) | Permission Match | Visibility Match | Result |
|---:|---|---|---|---|---|
| 1 | `Dashboard` (`/dashboard`) | `overview` (`LiteProjectManagerDashboard`) | Yes | Yes | **PASS** |
| 2 | `Operations` (`/operations`) | `dailyLogs` (`LiteDailyLogScreen`) + `weeklyReports` | Yes | Partial (split into 2 Lite modules) | **PARTIAL** |
| 3 | `Projects` (`/projects`) | `projects` (`ProjectsScreen`) | Yes | Yes | **PASS** |
| 4 | `Sites` (`/sites`) | `sites` (`SitesScreen`) | Yes | Yes | **PASS** |
| 5 | `Approvals` (`/approvals`) | Nested in `weeklyReports` & `tradeBills` (`SiteApprovalDetailScreen`) | Yes | No standalone `LiteModule` | **GAP** |
| 6 | `Team` (`/team`) | `team` (`UsersScreen`) | Yes | Yes | **PASS** |
| 7 | `Procurement` (`/procurement`, conditional on `advancedFinanceModules && planHas('procurement')`) | `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports` | Partial (Flutter checks `procurement*` / `financeBudgetView`, not `advancedFinanceModules`) | Partial | **GAP** |
| 8 | `Workforce` (`/workforce`, conditional on `advancedFinanceModules && planHas('finance')`) | Non-financial 14-trade Headcount inside `dailyLogs` | Partial (wage payroll excluded on Lite) | No standalone `Workforce` module | **GAP** |
| 9 | `Claims` (`/finance/claims`, conditional on `advancedFinanceModules && planHas('subcontractor')`) | None (`tradeBills` covers invoice/bill workflows when `financeInvoice*` granted) | Partial | No standalone `Claims` module | **GAP** |

---

## 2. Module Differences

### A. Web Modules Missing as Standalone Flutter Modules
1. **`Approvals` (`/approvals`):** Accessible to `project_manager` on Web (`DECISION_VIEW_ROLES` in `project-permissions.ts:86-97`); no standalone `LiteModule.approvals` in Flutter (handled inside `WeeklyReports` & `TradeBills`).
2. **`Workforce` (`/workforce`):** Conditional on Web (`canViewWorkforce && advancedFinanceModules && planHas('finance')`); Flutter Lite exposes non-financial 14-trade Headcount inside `DailyLogs` without wage payroll.
3. **`Claims` (`/finance/claims`):** Conditional on Web (`canViewClaims && advancedFinanceModules && planHas('subcontractor')`); no standalone `LiteModule.claims` in Flutter.

### B. Flutter Modules Missing as Top-Level Web Navbar Modules
1. **Valid Mobile / Lite-Specific Modules (8):** `learning`, `calculators`, `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `notifications`.
2. **Web Sub-Sections Promoted to Top-Level in Flutter (3):** `drawings` (under `/projects/[projectId]` on Web), `weeklyReports` (under `/operations` & `/sites/[siteId]` on Web), `settings` (`ProfileScreen` — AccountMenu on Web).

### C. Matching Modules
- `Dashboard`/`overview`, `Projects`/`projects`, `Sites`/`sites`, `Team`/`team`, and `Operations` -> `dailyLogs` + `weeklyReports`.

---

## 3. Financial Permissions & Role Identifiers

- **Identifiers (`project_manager`, `main_engineer_project_manager`):**
  - Flutter (`lite_persona.dart:52-54`, `rbac_permissions.dart:170`) normalizes both to `project_manager`.
  - Web (`roles.ts:104-106`) normalizes `'project_manager'`, `'Main Engineer / Project Manager'`, and `'Project Manager'` to `'project_manager'`.
- **Financial Gating:**
  - `financeInvoiceCreate`, `financeInvoiceReview`, `financeInvoiceApprove` -> `LiteModule.tradeBills` (hidden by default for `project_manager`).
  - `financeBudgetView`, `procurementRequestCreate`, `procurementRequestReview`, `procurementPoCreate` -> `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`.
  - **Gap:** Web additionally gates `Procurement` behind `advancedFinanceModules && planHas('procurement')` (`Navbar.tsx:209`), whereas Flutter checks RBAC permissions only.

---

## 4. Final Audit Results

- **A. Web Audit:** **6** base modules (`Dashboard`, `Operations`, `Projects`, `Sites`, `Approvals`, `Team`) + **3** conditional (`Procurement`, `Workforce`, `Claims`) = **9 max**; `Finance`, `Audit Logs`, `Plan/Billing`, and `Platform` restricted.
- **B. Flutter Audit:** **14** non-financial modules + **3** `Purchase*` modules (unlocked by default `project_manager` `procurement*` permissions) + **1** conditional (`tradeBills`) = **17 default / 18 max**; `LitePlanBillingScreen`, `ProjectPlanUpgradeScreen`, and AI (`lite_500`, `403 AI_DISABLED_ON_PLAN`) restricted.
- **C. Web vs Flutter:** **4** exact matches (`overview`, `projects`, `sites`, `team`), **1** split match (`operations` -> `dailyLogs` + `weeklyReports`), **3** Web-only/missing standalone (`Approvals`, `Workforce`, `Claims`), **11** Flutter-only/promoted (`drawings`, `weeklyReports`, `learning`, `calculators`, `storage*`, `purchaseWeekly/Monthly`, `notifications`, `settings`), **1** gating difference (`advancedFinanceModules` flag on Web Procurement).
- **D. Final Status:** **`PARTIAL`** (Live backend API, DB, and physical device verification remain **`BLOCKED`** without live role credentials and a connected mobile device).
