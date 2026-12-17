# IRIS Lite — Design Team Audit (`architect_design_engineer`)

- **Web Source (`HireIris-AI`):** `BLOCKED` (repository not in workspace).
- **Flutter Modules (12):** `overview`, `projects`, `sites`, `drawings`, `dailyLogs` (read-only), `learning`, `calculators`, `notifications`, `settings` (`ProfileScreen`), `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`.
- **Primary Bottom Tabs (5):** `overview`, `projects`, `drawings`, `learning`, `settings`.
- **Financial & Trade Bills Restrictions:** `tradeBills`, `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports` excluded in `LiteModuleCatalog` and blocked in `LiteNavigator`; financial KPIs hidden in `LiteDesignDashboard`.
- **Automated Test Evidence:** `lite_five_role_dashboards_test.dart`, `drawing_viewer_test.dart`, `lite_prompt3_security_offline_test.dart` passed.
- **Live API / DB / AI:** Live API & DB persistence **`BLOCKED`**; AI disabled on `lite_500`.
- **Classification:** **`PARTIAL`**.
