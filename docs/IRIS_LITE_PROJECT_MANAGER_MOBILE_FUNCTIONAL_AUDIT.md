# IRIS Lite — Project Manager Mobile App Complete Functional Audit

**Scope:** Flutter Mobile Application ONLY (`fudho_app`)  
**Role:** Project Manager (`project_manager`, `main_engineer_project_manager`)  
**Plan:** `lite_500` (₹500/month, ₹5,000/year, `0` AI credits, `aiEnabled = false`, `403 AI_DISABLED_ON_PLAN`)  
**Audit Mode:** **AUDIT ONLY — ZERO CODE CHANGES**

---

## 1. Role Identification, Subscription & Navigation (Steps 1, 10, 11, 13)
- **Role Normalization:** `LitePersonaResolver.normalizeRoleId` (`lib/features/lite/lite_persona.dart:52-54`) and `RbacContext._normalizeRole` (`lib/core/auth/rbac_permissions.dart:170`) both map `project_manager` and `main_engineer_project_manager` → `'project_manager'` (`LitePersona.projectManager`).
- **Navigation (`lib/features/lite/lite_modules.dart:141-161, 216-223`, `lite_navigator.dart`):**
  - 5 primary bottom tabs: `Home` (`overview`), `Zones` (`projects`), `Daily Log` (`dailyLogs`), `Reports` (`weeklyReports`), `Profile` (`settings` → `ProfileScreen`).
  - 14 non-financial modules + up to 4 permission-gated financial/procurement modules (`tradeBills` gated by `financeInvoiceCreate || financeInvoiceReview || financeInvoiceApprove`; `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports` gated by `financeBudgetView || procurementRequestCreate || procurementRequestReview || procurementPoCreate`).
  - `LitePlanBillingScreen` and `ProjectPlanUpgradeScreen` remain restricted to `organizationAdmin`.
- **Lite Plan (`lib/core/lite/lite_plan.dart:2-33`):** `planId = 'lite_500'`, `aiCredits = 0`, `aiEnabled = false`, `403 AI_DISABLED_ON_PLAN` enforced in `AppFailure` (`lite_prompt3_security_offline_test.dart` passed).

---

## 2. Step-by-Step Module Audit Table (Step 14)

| Module | Screen / Widget (`lib/`) | Functionality | API | Permission | UI | Result |
|---|---|---|---|---|---|---|
| **Overview** | `LiteOverviewScreen` + `LiteProjectManagerDashboard` (`lite_overview_screen.dart`, `lite_project_manager_dashboard.dart`, `lite_dashboard_base.dart`) | **PASS** (Client KPIs, Manual Check, financial key stripping when `!pmHasFinance`) | **BLOCKED** (`liteApi.overview` live call) | **PASS** (RBAC & `pmHasFinance` enforced) | **PASS** (`lite_five_role_dashboards_test.dart`) | **PARTIAL** |
| **Projects** | `ProjectsScreen` + `ProjectDetailsScreen` (`features/projects/projects_screen.dart`) | **PASS** (Search, filter, project details, `fetchLiveData`) | **BLOCKED** (Live `/projects` call) | **PASS** (`projectView`, no Admin `ProjectPlanUpgradeScreen`) | **PASS** | **PARTIAL** |
| **Drawings** | `LiteDrawingsScreen` + `DrawingViewerScreen` (`lite_drawings_screen.dart`, `drawing_viewer_screen.dart`) | **PASS** (Search, category/superseded filter, revision history, `SUPERSEDED — DO NOT USE FOR EXECUTION` warning) | **BLOCKED** (Live `/projects/:id/documents` & Storage) | **PASS** (`designView` / `designApprove`) | **GAP** (`drawing_viewer_test.dart`: 1 pre-existing ambiguous `FilterChip` `"All"` finder) | **PARTIAL** |
| **Daily Logs** | `LiteDailyLogScreen` + `SitePhotoVerificationScreen` (`lite_daily_log_screen.dart`, `site_photo_verification_screen.dart`) | **PASS** (Daily log, live camera + GPS + SHA-256 photo engine, 14-trade Headcount, Cement `O + R - U`) | **BLOCKED** (Live `POST /sites/:siteId/photos` & DB) | **PASS** (`executionView`, `executionDailyReportCreate`) | **GAP** (`site_photo_verification_test.dart`: 1 pre-existing button label mismatch `"Start Live Camera Capture"`) | **PARTIAL** |
| **Weekly Reports** | `LiteWeeklyReportsScreen` + `WeeklyReportWizardScreen` (`lite_weekly_reports_screen.dart`) | **PASS** (`_canEdit = true`, `_canAcknowledge = true` for `projectManager`) | **BLOCKED** (Live report save/submit/acknowledge) | **PASS** (`reportView`) | **PASS** | **PARTIAL** |
| **Trade Bills** | `LiteTradeBillsScreen` + `NewTradeBillWithEvidenceScreen` + `SiteApprovalDetailScreen` (`lite_trade_bills_screen.dart`) | **PASS** (Requires `financeInvoiceCreate || Review || Approve` in `LiteNavigator` & `_load()`) | **BLOCKED** (Live bill create/approve) | **PASS** (Blocked when `invoiceAuthorized == false`) | **GAP** (`lite_trade_bills_test.dart`: 4 pre-existing UI text/widget mismatches) | **PARTIAL** |
| **Tools** | `LiteCalculatorsScreen` + 6 calculator screens (`lite_calculators_screen.dart`, `civil_calculator_screens.dart`) | **PASS** (Length/Diagonal, Area 20 shapes, Volume 15 shapes, Concrete IS 456, Weight IS 1786, Indian Unit Converter; zero AI) | **N/A** (Local deterministic math) | **PASS** (`calculators` allowed) | **PASS** (`lite_five_role_dashboards_test.dart`) | **PASS** *(Local/Client)* |
| **Learning** | `LiteLearningScreen` + `CivilSiteChecksHubScreen` + `ConstructionLearningScreen` (`lite_learning_screen.dart`) | **PASS** (Curated IS guides, tables, checklists, categories) | **BLOCKED** (Live progress sync if enabled) | **PASS** (`learning` allowed) | **PASS** | **PARTIAL** |

---

## 3. Automated Test Evidence & Live Blockers

- **Passing Suites (Directly Observed):**
  - `test/lite_role_catalog_test.dart`: **5/5 passed** (`task-24594`)
  - `test/lite_five_role_dashboards_test.dart`: **6/6 passed** (`task-24585`)
  - `test/lite_sidebar_permission_test.dart`: **6/6 passed** (`task-24585`)
  - `test/lite_daily_site_logs_test.dart`: **1/1 passed** (`task-24585`)
  - `test/lite_prompt3_security_offline_test.dart`: **4/4 passed** (`task-24585`)
- **Pre-existing Test Failures (Documented Separately, No Code Modified):**
  - `test/drawing_viewer_test.dart`: 1 passed, 1 failed (`FilterChip` `"All"` ambiguous finder).
  - `test/site_photo_verification_test.dart`: 1 passed, 1 failed (`"Start Live Camera Capture"` button text mismatch).
  - `test/lite_trade_bills_test.dart`: 3 passed, 4 failed (pre-existing UI text/DecoratedBox assertions).
  - `test/rbac_permissions_test.dart`: Compile error (`ZoneId`, `AppPermission.ZoneView`, `OrgMembership.ZoneRoles`).
- **Blocked Items:** Live `/auth/me`, live API CRUD persistence, Supabase Storage uploads, and physical Android/iOS UI testing remain **BLOCKED** without live `project_manager` / `main_engineer_project_manager` credentials and a connected mobile device.
