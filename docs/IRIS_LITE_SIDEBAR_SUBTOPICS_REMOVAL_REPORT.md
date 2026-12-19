# IRIS Lite — Sidebar Subtopics Removal Report

**Platform:** Flutter Mobile Application (`fudho_app`)  
**Scope:** IRIS Lite Sidebar UI ONLY (All Five Roles)

---

## 1. Sidebar Files Inspected
- `lib/features/lite/lite_sidebar_drawer.dart` (`LiteSidebarBuilder`, `LiteSidebarDrawer`, `_SidebarItemTile`)
- `lib/features/lite/lite_modules.dart` (`LiteModule`, `LiteModuleCatalog`)
- `lib/features/lite/lite_navigator.dart` (`LiteNavigator.open`)
- `lib/features/lite/lite_widgets.dart` (`LiteScaffold`)
- `lib/features/lite/purchase_storage/lite_purchase_screens.dart` & `lite_storage_screens.dart`

---

## 2. Subtopics Removed (Sidebar Only)
`LiteSidebarDrawer` had no `ExpansionTile` or nested child-list widgets; its subtopics were the four child-report entries listed inside `LiteSidebarBuilder._catalog` under `Finance & Reports`:
- `LiteModule.purchaseWeeklyReports` (`Purchase Weekly Reports`)
- `LiteModule.purchaseMonthlyReports` (`Purchase Monthly Reports`)
- `LiteModule.storageWeeklyReports` (`Storage Weekly Reports`)
- `LiteModule.storageMonthlyReports` (`Storage Monthly Reports`)

All four were removed from `LiteSidebarBuilder._catalog` in `lib/features/lite/lite_sidebar_drawer.dart`, leaving main modules only.

---

## 3. Five Role-Wise Sidebar Results (Main Modules Preserved)
1. **Organisation Admin** (`organization_owner`, `organization_admin`):
   - Preserved: `Overview`, `Operations`, `Notifications`, `Zones`, `Sites`, `Team`, `Drawings`, `Daily Logs`, `Weekly Reports`, `Trade Bills`, `Purchase Management`, `Storage Management`, `Tools`, `Learning`, `Settings`.
   - Subtopics removed: Purchase Weekly/Monthly Reports, Storage Weekly/Monthly Reports.
2. **Design Team** (`architect_design_engineer`):
   - Preserved: `Overview`, `Notifications`, `Zones`, `Sites`, `Drawings`, `Daily Logs` (when permitted), `Storage Management`, `Tools`, `Learning`, `Settings`.
   - Subtopics removed: Storage Weekly/Monthly Reports.
3. **Project Manager** (`project_manager`, `main_engineer_project_manager`):
   - Preserved: `Overview`, `Operations`, `Notifications`, `Zones`, `Sites`, `Team`, `Drawings`, `Daily Logs`, `Weekly Reports`, `Trade Bills` (when permitted), `Purchase Management` (when permitted), `Storage Management`, `Tools`, `Learning`, `Settings`.
   - Subtopics removed: Purchase Weekly/Monthly Reports, Storage Weekly/Monthly Reports.
4. **Accounts Manager** (`finance_manager`):
   - Preserved: `Overview`, `Notifications`, `Zones`, `Sites`, `Team`, `Weekly Reports`, `Trade Bills`, `Purchase Management`, `Settings`.
   - Subtopics removed: Purchase Weekly/Monthly Reports.
5. **Site Engineer** (`civil_site_engineer`):
   - Preserved: `Overview`, `Notifications`, `Zones`, `Sites`, `Drawings`, `Daily Summary`, `Site Checks`, `Daily Headcount (14 Trades)`, `Cement Register`, `Storage Management`, `Weekly Reports`, `Tools`, `Learning`, `Settings`.
   - Subtopics removed: Storage Weekly/Monthly Reports.

---

## 4. Existing Routes & Child-Page Accessibility Preserved
- `LiteModuleCatalog`, `LiteNavigator.open`, `AppRoutes` (`/lite/purchase-weekly-reports`, `/lite/purchase-monthly-reports`, `/lite/storage-weekly-reports`, `/lite/storage-monthly-reports`), and all screen classes remain untouched.
- Child-page access verified in source:
  - `LitePurchaseScreen` (`lib/features/lite/purchase_storage/lite_purchase_screens.dart`) directly opens `LitePurchaseWeeklyReportScreen` and `LitePurchaseMonthlyReportScreen`.
  - `LiteStorageScreen` (`lib/features/lite/purchase_storage/lite_storage_screens.dart`) directly opens `LiteStorageWeeklyReportScreen` and `LiteStorageMonthlyReportScreen`.

---

## 5. Verification & Remaining Issues
- `flutter analyze --no-pub lib/features/lite/lite_sidebar_drawer.dart test/lite_sidebar_permission_test.dart`
- `flutter test --no-pub -j 1 test/lite_sidebar_permission_test.dart test/lite_premium_sidebar_test.dart test/lite_role_catalog_test.dart test/lite_horizontal_nav_scroll_test.dart`
- **Pre-existing unrelated issue:** `test/lite_purchase_storage_test.dart` has pre-existing compilation errors (`Zone` / `ZoneId` / `byZoneBytes`) from an earlier refactor and was not modified.
