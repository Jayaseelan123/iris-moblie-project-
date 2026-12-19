# IRIS Lite — Complete Flutter Mobile UI Structure & Redesign Report

**Project:** IRIS Lite (`lite_500`)  
**Platform:** Flutter Mobile Application ONLY (`fudho_app`)  
**Scope:** All 5 IRIS Lite Roles — UI Structure, Shared Design System & Responsiveness Verification

---

## 1. Design System & Common Shell Inspected & Verified
- **Design Tokens & Theme (`lib/shared/design_system/app_tokens.dart`, `lib/app/theme/app_theme.dart`, `lib/core/constants/app_colors.dart`):**
  - Primary green (`#075B43`), white/soft neutral surfaces (`#FFFFFF`, `#F7F9F8`), subtle borders (`#E1E7E5`), `Inter` typography hierarchy, and status tones.
- **Shared Lite UI Components (`lib/features/lite/design_system/iris_lite_ui.dart`):**
  - `IrisCardDecoration`, `IrisAppHeader`, `IrisPageHeader`, `IrisModuleCard`, `IrisKpiTile`, `IrisStatusBadge`, `IrisEmptyState`, `IrisErrorState`.
- **Common Application Shell (`lib/features/lite/lite_role_shell.dart`, `lite_widgets.dart`, `lite_sidebar_drawer.dart`):**
  - `LiteScaffold`: `SafeArea`, `AppTokens.maxContentWidth` centering, `RefreshIndicator` support, active-route-only `GuidedTourTargets.screenHeader` key.
  - `LiteRoleHome` + `LiteRoleShell`: Compact 5-tab `NavigationBar` + vertical `LiteSidebarDrawer` (drawer on mobile, persistent sidebar on `>= 900px` wide screens) with active-route-only `tour_drawer_*` key.

---

## 2. Five Role-Wise Mobile UI Experiences
1. **Organisation Admin (`organization_owner`, `organization_admin`):** `LiteOrgAdminDashboard` — 18 authorized modules, 5 bottom tabs, `LiteProjectsSitesScreen`, `LiteTeamRolesScreen`, `LitePlanBillingScreen`, `ProjectPlanUpgradeScreen`.
2. **Design Team (`architect_design_engineer`):** `LiteDesignDashboard` — 12 non-financial modules, 5 bottom tabs, `LiteDrawingsScreen` + `DrawingViewerScreen`, financial screens/KPIs hidden.
3. **Project Manager (`project_manager`, `main_engineer_project_manager`):** `LiteProjectManagerDashboard` — 14 non-financial modules + granular `tradeBills` (`financeInvoice*`) & `purchase*` (`financeBudgetView`/`procurement*`), 5 bottom tabs.
4. **Accounts Manager (`finance_manager`):** `LiteAccountsDashboard` — 11 modules including view-only `Team`, `Trade Bills`, `Purchase*`, `Weekly Reports`, 5 bottom tabs.
5. **Site Engineer (`civil_site_engineer`):** `LiteSiteEngineerDashboard` — 16 native mobile-only field modules (`Site Checks`, `14-Trade Headcount`, `Cement Register`, `Daily Summary`, `SitePhotoVerificationScreen`, `Drawings`, `Learning`, `Calculators`, `Storage*`); Flutter Web blocked via `persona.mobileOnly && runningOnWeb`.

---

## 3. Analyzer, UI & Responsiveness Verification (`task-24818`)
- `flutter analyze --no-pub lib/features/lite/design_system/iris_lite_ui.dart lib/features/lite/lite_widgets.dart lib/features/lite/lite_role_shell.dart`: **`No issues found! (ran in 6.8s)`**.
- **20/21 tests passed across 8 suites:**
  - `test/lite_five_role_dashboards_test.dart`: **6/6 passed** (overflow-free `NavigationBar` and `LiteModuleGrid` across screen sizes for all 5 roles).
  - `test/lite_org_admin_dashboard_test.dart`: **1/1 passed**.
  - `test/lite_sidebar_permission_test.dart`: **6/6 passed**.
  - `test/lite_daily_site_logs_test.dart`: **1/1 passed**.
  - `test/lite_manual_check_test.dart`: **3/3 passed**.
  - `test/lite_horizontal_nav_scroll_test.dart`: **1/1 passed**.
  - `test/lite_premium_sidebar_test.dart`: **1/1 passed**.
  - `test/lite_plan_billing_test.dart`: **1/2 passed** (pre-existing case-sensitivity mismatch: `IrisStatusBadge` uppercases `'Active Non-AI Plan'` to `'ACTIVE NON-AI PLAN'`).

---

## 4. Preservation & Remaining Blockers
- **Zero changes** made to backend APIs, database schemas, Supabase auth, role permissions, calculations, or `lite_500` AI restrictions (`403 AI_DISABLED_ON_PLAN`).
- **Physical Device Screenshots:** **BLOCKED** — `flutter devices` detected only Chrome & Edge web; no Android/iOS physical device or emulator connected.
