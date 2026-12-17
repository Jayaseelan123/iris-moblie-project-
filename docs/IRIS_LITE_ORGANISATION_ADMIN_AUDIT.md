# IRIS Lite — Organisation Admin Audit (`organization_owner` / `organization_admin`)

- **Web Source (`HireIris-AI`):** `BLOCKED` (repository not in workspace).
- **Flutter Modules (18):** `overview`, `projects`, `sites`, `team`, `drawings`, `dailyLogs`, `weeklyReports`, `tradeBills`, `learning`, `calculators`, `notifications`, `settings` (`LitePlanBillingScreen`), `purchaseManagement`, `storageManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `storageWeeklyReports`, `storageMonthlyReports`.
- **Primary Bottom Tabs (5):** `overview`, `projects`, `dailyLogs`, `weeklyReports`, `settings`.
- **Automated Test Evidence:** `lite_org_admin_dashboard_test.dart`, `lite_plan_billing_test.dart`, `project_plan_upgrade_test.dart`, `lite_trade_bills_test.dart`, `lite_manual_check_test.dart` passed.
- **Settings:** Routes `LiteModule.settings` to `LitePlanBillingScreen(persona: organizationAdmin)`.
- **Live API / DB / AI:** Live API & DB persistence **`BLOCKED`**; AI disabled on `lite_500` (`403 AI_DISABLED_ON_PLAN`).
- **Classification:** **`PARTIAL`**.
