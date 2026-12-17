# IRIS Lite — Site Engineer Audit (`civil_site_engineer`)

- **Web Source (`HireIris-AI`):** `BLOCKED` (repository not in workspace).
- **Flutter Modules (16):** `overview`, `projects`, `sites`, `siteChecks`, `headcount`, `cementRegister`, `dailySummary`, `drawings`, `weeklyReports`, `learning`, `calculators`, `notifications`, `settings` (`ProfileScreen`), `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`.
- **Primary Bottom Tabs (5):** `overview`, `siteChecks`, `dailySummary`, `drawings`, `settings`.
- **Mobile-Only & Financial Privacy:** `LiteRoleHome` blocks Flutter Web (`persona.mobileOnly && runningOnWeb`); `tradeBills` & `purchase*` blocked in `LiteModuleCatalog` and `LiteNavigator`; financial KPIs stripped in `LiteDashboardBaseState`.
- **Automated Test Evidence:** `lite_five_role_dashboards_test.dart`, `site_photo_verification_test.dart`, `lite_daily_site_logs_test.dart`, `lite_prompt3_security_offline_test.dart` passed.
- **Live API / DB / AI:** Live API & DB persistence & backend `WEB_ACCESS_BLOCKED` **`BLOCKED`**; AI disabled on `lite_500`.
- **Classification:** **`PARTIAL`**.
