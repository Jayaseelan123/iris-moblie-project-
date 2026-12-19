# IRIS Lite — Attached Log Error Investigation & Root-Cause Fix Report

**Project:** IRIS Lite (`fudho_app`)  
**Mode:** Explore → Trace → Fix → Retest  
**Note on `Pasted text.txt`:** `Pasted text.txt` was not present in the workspace or artifacts directory (`UNAVAILABLE`), so exact log line numbers from `Pasted text.txt` are marked `N/A`. All six confirmed error groups specified in the request were traced in the live Flutter source code and fixed at their root causes.

---

## 1. Complete Error Inventory

| # | Error Group | Endpoint / Widget | Source File & Function | Root Cause | Status |
|---|---|---|---|---|---|
| 1 | Registration payment status API `404 Not Found` | `GET /api/v1/auth/registration-payment/status` | `lib/features/auth/auth_gate.dart` (`_AuthGateState._checkAccessGates`) | `AuthGate` probed `/auth/registration-payment/status` whenever `hasOrg == false` before calling `refreshMemberships()`, even for active org users with no pending payment token. | `FIXED` |
| 2 | Duplicate `GlobalKey` (`tour_header_weeklyReports`, parent `PreferredSize`) | `LiteScaffold` / `PreferredSize` | `lib/features/lite/lite_widgets.dart` (`LiteScaffold.build`) | `LiteWeeklyReportsScreen` (and other `LiteScaffold` screens) remained mounted inside `LiteRoleShell`'s `IndexedStack` while another instance was pushed on `Navigator`, both attaching `GuidedTourTargets.screenHeader(resolvedActive)`. | `FIXED` |
| 3 | Trade Bills `422` validation failure (`tradeCategory must be one of: shuttering, procurement, ceiling_plastering, wall_plastering, waterproofing, tile_laying`) | `POST /api/v1/projects/{projectId}/trade-bills` | `lib/features/lite/purchase_storage/lite_purchase_screens.dart` (`_LitePurchaseScreenState._openCreateDialog`) | Dropdown used non-backend values (`materials`, `masonry`, `steel`, `electrical`, `plumbing`) and defaulted to `'materials'`. | `FIXED` |
| 4 | `A TextEditingController was used after being disposed.` | `_openCreateDialog`, `_transition('paid')` | `lib/features/lite/purchase_storage/lite_purchase_screens.dart` | Local `TextEditingController`s were disposed immediately after `await showDialog(...)` while the dialog exit animation/widgets were still active. | `FIXED` |
| 5 | Flutter framework assertion (`framework.dart:6281`) | `StatefulBuilder` / `AlertDialog` | `lib/features/lite/purchase_storage/lite_purchase_screens.dart` | Downstream lifecycle assertion from calling `setModal` / reading disposed controllers after dialog dismissal during async `createTradeBill`. | `FIXED` |
| 6 | `Looking up a deactivated widget's ancestor is unsafe.` | `setModal` / `Navigator.of(ctx)` after `await` | `lib/features/lite/purchase_storage/lite_purchase_screens.dart` | Unchecked `setModal` in `catch` block and `context` usage after `await` when the dialog/parent had unmounted. | `FIXED` |

---

## 2. Exact Fixes Applied

1. **`lib/features/auth/auth_gate.dart` (`_AuthGateState._checkAccessGates`)**
   - Restores Supabase session if needed and runs `api.refreshMemberships()` **first** when there is no pending registration payment token.
   - Probes `getRegistrationPaymentStatus()` only when a `pendingToken` exists, `/auth/me` explicitly signals `REGISTRATION_PAYMENT_REQUIRED`, or an authenticated user resolves with 0 active organizations.
   - Preserves `ApiService.getRegistrationPaymentStatus` handling for both `200` and `404` without faking payment success when a pending token exists.
2. **`lib/features/lite/lite_widgets.dart` (`LiteScaffold.build`)**
   - Attaches `GuidedTourTargets.screenHeader(resolvedActive)` only when `!showBackButton && TickerMode.valuesOf(context).enabled && (ModalRoute.of(context)?.isCurrent ?? true)`.
3. **`lib/features/lite/purchase_storage/lite_purchase_screens.dart`**
   - Extracted `_CreatePurchaseBillDialog` (`StatefulWidget`) and `_SettlementReferenceDialog` (`StatefulWidget`) so controllers are owned and disposed strictly in `State.dispose()`.
   - Replaced invalid categories with the exact 6 backend-approved enum values: `procurement`, `shuttering`, `ceiling_plastering`, `wall_plastering`, `waterproofing`, `tile_laying`.
   - Added `_submitting` guard against duplicate submissions, pre-submit category validation, `mounted` checks after `await`, and preserved form inputs on validation/API error.

---

## 3. Verification & Remaining Blockers

- **Regression Test File Added:** `test/lite_attached_log_fixes_test.dart`
- **Tests Executed:**
  - `flutter analyze --no-pub lib/features/auth/auth_gate.dart lib/features/lite/lite_widgets.dart lib/features/lite/purchase_storage/lite_purchase_screens.dart test/lite_attached_log_fixes_test.dart`
  - `flutter test --no-pub -j 1 test/lite_attached_log_fixes_test.dart test/lite_sidebar_permission_test.dart test/lite_five_role_dashboards_test.dart test/lite_org_admin_dashboard_test.dart`
- **Remaining Blockers:**
  - Live `flutter run -d chrome` end-to-end verification with authenticated organization credentials and physical Android/iOS device testing remain `BLOCKED` (no user credentials or physical device connected in this environment).
