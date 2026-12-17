# IRIS Lite — Role Functionality Parity

- **Web vs Flutter Parity Status:** **`NOT VERIFIED` / `BLOCKED`** (Web source repository `HireIris-AI` and live test credentials unavailable).
- **Flutter-Verified Core Workflows (`31/31` tests in `task-24375`, `6/6` in `lite_sidebar_permission_test.dart`):**
  - `LiteOverviewScreen` & `ManualCheckScreen` (`lite_manual_check_test.dart`).
  - `LiteDrawingsScreen` & `DrawingViewerScreen` with `SUPERSEDED — DO NOT USE FOR EXECUTION` warning (`drawing_viewer_test.dart`).
  - `LiteDailyLogScreen` with 14-trade Headcount & Cement `Opening + Received - Used` (`lite_daily_site_logs_test.dart`).
  - `SitePhotoVerificationScreen` & `SitePhotoVerificationEngine` with GPS + timestamp + SHA-256 (`site_photo_verification_test.dart`).
  - `LiteTradeBillsScreen`, `NewTradeBillWithEvidenceScreen`, `SiteApprovalDetailScreen` (`lite_trade_bills_test.dart`).
  - `LitePlanBillingScreen` & `ProjectPlanUpgradeScreen` (`lite_plan_billing_test.dart`, `project_plan_upgrade_test.dart`).
  - `LiteCalculatorsScreen` (`lite_five_role_dashboards_test.dart`).
  - `LitePlan` (`lite_500`, `aiCredits = 0`, `aiEnabled = false`, `403 AI_DISABLED_ON_PLAN` in `lite_prompt3_security_offline_test.dart`).
