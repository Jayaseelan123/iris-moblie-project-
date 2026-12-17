# IRIS Lite — Accounts Manager Audit (`finance_manager`)

- **Web Source (`HireIris-AI`):** `BLOCKED` (repository not in workspace).
- **Flutter Modules (10):** `overview`, `projects`, `sites`, `weeklyReports`, `tradeBills`, `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `notifications`, `settings` (`ProfileScreen`).
- **Primary Bottom Tabs (5):** `overview`, `weeklyReports`, `tradeBills`, `notifications`, `settings`.
- **Restricted / Excluded:** `drawings`, `dailyLogs`, `siteChecks`, `headcount`, `cementRegister`, `learning`, `calculators`, `storage*`, `team`, `LitePlanBillingScreen`.
- **Automated Test Evidence:** `lite_trade_bills_test.dart` confirms Accounts Manager opens active New Trade Bill (`NewTradeBillWithEvidenceScreen`) and approval workflows.
- **Live API / DB / AI:** Live API & DB persistence **`BLOCKED`**; AI disabled on `lite_500`.
- **Classification:** **`PARTIAL`**.
