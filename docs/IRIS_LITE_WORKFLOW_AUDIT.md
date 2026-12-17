# IRIS Lite — Workflow Audit

## Verified Client Workflows (Source + Automated Widget/Unit Tests)
- **Manual Check:** `LiteOverviewScreen` → `ManualCheckScreen` (`lite_manual_check_test.dart` passed).
- **Drawings & Viewer:** `LiteDrawingsScreen` (search, category, superseded filter) → `DrawingViewerScreen` (`SUPERSEDED — DO NOT USE FOR EXECUTION` warning, `drawing_viewer_test.dart` passed).
- **Daily Logs, 14-Trade Headcount & Cement Register:** `LiteDailyLogScreen` (`LiteHeadcountTrades.trades` = 14, `Closing = Opening + Received - Used`, `lite_daily_site_logs_test.dart` passed).
- **Site Photo Verification:** `SitePhotoVerificationScreen` & `SitePhotoVerificationEngine` (live camera, GPS accuracy, timestamp, SHA-256 hash, `site_photo_verification_test.dart` passed).
- **Trade Bills & Approval:** `NewTradeBillWithEvidenceScreen` (`Qty * Rate + Tax`, signature, photo) & `SiteApprovalDetailScreen` (8-item checklist / reject reason, `lite_trade_bills_test.dart` passed).
- **Plan & Upgrade:** `LitePlanBillingScreen` & `ProjectPlanUpgradeScreen` (Admin-only, `lite_plan_billing_test.dart` & `project_plan_upgrade_test.dart` passed).
- **Calculators:** `LiteCalculatorsScreen` (`lite_five_role_dashboards_test.dart` passed).

## Live End-to-End Backend Workflows
- **`BLOCKED`:** Live record creation, persistence across restart, status transitions on server, and Supabase Storage uploads could not be executed without live role credentials.
