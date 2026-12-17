# IRIS Lite — Flutter UI Redesign Report

**Scope:** UI/UX only. API, auth, permissions, subscription rules, calculations, and workflows unchanged.

**Reference:** Projects & Sites green/white construction ERP design language.

## Design system

New shared components in `lib/features/lite/design_system/iris_lite_ui.dart`:

- `IrisAppHeader` — official `iris_logo.png` + title/subtitle
- `IrisPageHeader` — page title, description, action row
- `IrisStatCard` / `IrisStatRow` — pastel KPI cards
- `IrisPrimaryButton` / `IrisSecondaryButton`
- `IrisSearchBar` / `IrisFilterChips`
- `IrisModuleCard` / `IrisStatusBadge` / `IrisSectionHeader`
- `IrisEmptyState` / `IrisLoadingState` / `IrisErrorState`
- `IrisFormField` / `IrisResponsiveGrid`

Brand palette reused from `AppColors` (`#075B43` primary green).

## Shell & roles

- `LiteScaffold` — Iris branded app bar on all Lite module screens
- `LiteRoleShell` — refined bottom navigation (role-specific tabs preserved)
- `LiteDashboardBase` — IRIS Construction header + logo for all five role dashboards
- `LiteKpiChip` / `LiteModuleGrid` / `LiteStateView` — restyled to design system
- Sidebar drawer header polish (navigation logic unchanged)

Five role experiences remain independent (Org Admin, Design, PM, Accounts, Site Engineer).

## Modules redesigned (visual)

Projects & Sites (reference layout), Drawings, Daily Logs, Team, Headcount, Cement, Learning, Calculators, Notifications, Trade Bills, Weekly/Enterprise/14-day/Monthly reports, Purchase & Storage, Plan/Billing, Civil Site Checks, Construction Learning, Site Photos, Trade Bill workflows, Weekly report wizard, calculator screens.

## Validation

- `flutter analyze` on Lite redesign paths: **0 errors** (pre-existing naming infos only)
- `test/lite_role_catalog_test.dart` — passed
- `test/lite_five_role_dashboards_test.dart` — passed (tabs, grids, SE web block, calculators, messaging)

## Preserved

- All API endpoints and models
- Authentication / RBAC / subscription checks
- Existing callbacks and form validation
- SUPERSEDED drawing banner text
- Live camera / GPS photo workflow
- Role-specific module catalogs and bottom tabs

## Screenshots

Capture on device/emulator after `flutter run` for each role home + Projects & Sites (before images were the prior green Lite UI; after matches Iris header + KPI + filter-chip language).
