# IRIS Lite — UI Audit (Five Roles)

- **Automated Layout & Overflow Tests (`task-24375`):**
  - `lite_five_role_dashboards_test.dart`: All 5 personas have distinct bottom navigation tabs and render `NavigationBar` + `LiteModuleGrid` without overflow across screen sizes.
  - `lite_org_admin_dashboard_test.dart`: `LiteOrgAdminDashboard` renders without overflow.
  - `lite_trade_bills_test.dart`: `LiteTradeBillsScreen` renders without overflow.
  - `lite_daily_site_logs_test.dart`: `LiteDailyLogScreen` renders without overflow.
- **Physical Android / iOS Device Inspection:** **`BLOCKED`** (`flutter devices` returned only `Chrome (web)` and `Edge (web)`; 0 live mobile screenshots captured).
