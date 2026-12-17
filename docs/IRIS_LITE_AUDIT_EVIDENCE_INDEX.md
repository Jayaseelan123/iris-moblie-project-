# IRIS Lite — Audit Evidence Index

## 1. Flutter Source Files Inspected
- `lib/features/lite/lite_modules.dart` (`LiteModule` lines 7–30; `modulesFor` lines 103–195; `primaryTabs` lines 198–241; `authorizedModules` lines 249–262; `LiteHeadcountTrades` lines 283–304)
- `lib/features/lite/lite_navigator.dart` (lines 31–108)
- `lib/features/lite/lite_persona.dart` (lines 4–79)
- `lib/core/auth/rbac_permissions.dart` (lines 6–188, 268–298)
- `lib/core/lite/lite_plan.dart` (lines 2–33)
- `lib/core/constants/api_endpoints.dart` (lines 1–31)
- `lib/features/lite/dashboards/lite_project_manager_dashboard.dart` (lines 1–72)
- `lib/features/lite/screens/lite_daily_log_screen.dart` (lines 1–90)
- `migrations/20260330_no_saas_membership_product.sql`

## 2. Security Checks
- `Select-String -Path "lib\**\*.dart" -Pattern "service_role"` -> **0 matches** (no Supabase `service_role` key in Flutter client code).

## 3. Automated Test Runs
- **`task-24375`:** 11 Lite role/RBAC/security/workflow test suites -> **`31/31` passed** (`0` failed).
- **`task-24430`:** `flutter test --no-pub test/lite_sidebar_permission_test.dart test/rbac_permissions_test.dart` -> `lite_sidebar_permission_test.dart` (`6/6` passed), `rbac_permissions_test.dart` (failed compilation at lines 104, 112, 121, 123, 144).

## 4. Unavailable Evidence (`BLOCKED`)
- `HireIris-AI` Next.js Web repository source (`apps/web`).
- Authorised live test credentials for the 5 roles.
- Physical Android / iOS device or emulator (`flutter devices` returned Chrome & Edge only).
