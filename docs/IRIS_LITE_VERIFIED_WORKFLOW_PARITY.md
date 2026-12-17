# IRIS Lite — Verified Workflow Parity

- **SOURCE & TEST VERIFIED (Flutter Client):**
  - `lite_manual_check_test.dart`: `LiteOverviewScreen` → `ManualCheckScreen` (`LitePlan` AI disabled card).
  - `drawing_viewer_test.dart`: `LiteDrawingsScreen` → `DrawingViewerScreen` (`SUPERSEDED — DO NOT USE FOR EXECUTION` banner).
  - `lite_daily_site_logs_test.dart`: `LiteDailyLogScreen` (14-trade Headcount + Cement `O + R - U`).
  - `site_photo_verification_test.dart`: `SitePhotoVerificationScreen` (live camera, GPS accuracy, timestamp, SHA-256).
  - `lite_trade_bills_test.dart`: `NewTradeBillWithEvidenceScreen` (`Qty * Rate + Tax`, photo, signature) & `SiteApprovalDetailScreen` (8-item checklist / reject reason).
  - `lite_plan_billing_test.dart` & `project_plan_upgrade_test.dart`: Admin-only `LitePlanBillingScreen` & `ProjectPlanUpgradeScreen`.
- **LIVE WEB / LIVE API / DATABASE:** **`BLOCKED`** — no live credentials for the 5 roles and no live PostgreSQL/Supabase access to execute end-to-end persistence or live Web UI walkthroughs.
