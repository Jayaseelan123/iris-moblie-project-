# IRIS Lite — Project Manager Audit (`project_manager` / `main_engineer_project_manager`)

- **Web Source (`HireIris-AI`):** `BLOCKED` (repository not in workspace).
- **Flutter Catalog (`modulesFor(LitePersona.projectManager)`):** 18 entries (`overview`, `projects`, `sites`, `team`, `drawings`, `dailyLogs`, `weeklyReports`, `tradeBills`, `learning`, `calculators`, `notifications`, `settings`, `purchaseManagement`, `storageManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `storageWeeklyReports`, `storageMonthlyReports`).
- **Runtime Authorized Modules:** `14` by default (4 `isFinancial` modules stripped by `authorizedModules` unless backend grants `financeBudgetView`, `financeInvoiceCreate`, `financeInvoiceReview`, or `financeInvoiceApprove`).
- **Primary Bottom Tabs (5):** `overview`, `projects`, `dailyLogs`, `weeklyReports`, `settings` (`ProfileScreen`).
- **Automated Test Evidence:** `lite_five_role_dashboards_test.dart`, `lite_trade_bills_test.dart`, `lite_daily_site_logs_test.dart`, `site_photo_verification_test.dart`, `drawing_viewer_test.dart` passed.
- **Live API / DB / AI:** Live API & DB persistence **`BLOCKED`**; AI disabled on `lite_500`.
- **Classification:** **`PARTIAL`**.
