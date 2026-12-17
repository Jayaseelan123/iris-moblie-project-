# IRIS Lite — Final Verified Web vs Flutter Audit (`lite_500`)

**Audit Date:** 2026-12-17  
**Web Source Inspected:** `C:\Users\ADMIN\Downloads\HireIris-AI-main (1)\HireIris-AI-main\apps\web` (**SOURCE VERIFIED**)  
**Flutter Source Inspected:** `c:\Users\ADMIN\Downloads\irisapp project\fudho_app` (**SOURCE VERIFIED**)  
**Audit Mode:** Audit-only (zero code, schema, API, or test modifications).

## 1. Verification Levels Achieved
- **SOURCE VERIFIED:** Web (`apps/web/app/**/page.tsx`, `components/Navbar.tsx`, `lib/auth/roles.ts`, `lib/auth/project-permissions.ts`, `lib/auth/platform-access.ts`, `lib/auth/canonical-permissions.ts`, `lib/dashboard/role-workspace.ts`, `lib/subscriptions/plans.ts`, `drizzle/0061_subscription_plans.sql`) and Flutter (`lib/features/lite/lite_modules.dart`, `lite_navigator.dart`, `lite_persona.dart`, `core/auth/rbac_permissions.dart`, `core/lite/lite_plan.dart`).
- **TEST VERIFIED:** `test/lite_sidebar_permission_test.dart` (`6/6` passed in `task-24451`), plus 11 Lite suites (`31/31` passed in `task-24375`). `test/rbac_permissions_test.dart` failed compilation (`BUG-001`).
- **LIVE WEB / LIVE API / DATABASE / DEVICE VERIFIED:** **`BLOCKED`** (no live role credentials, no live DB access, and no physical Android/iOS device connected).

## 2. Key Findings
1. **Web `Navbar.tsx` has 11 max top-level tenant modules** (`Dashboard`, `Operations`, `Projects`, `Sites`, `Finance`, `Procurement`, `Workforce`, `Claims`, `Approvals`, `Team`, `Audit Logs`) + `AccountMenu` (`Plan`/`Billing`, `Team`).
2. **Site Engineer (`civil_site_engineer`) Web Block:** `apps/web/lib/auth/platform-access.ts` (`L8-56`) enforces `WEB_ACCESS_BLOCKED` unless `X-IRIS-Client: mobile` is sent; Flutter `LiteRoleHome` mirrors this by blocking Flutter Web (`persona.mobileOnly && runningOnWeb`).
3. **Lite Plan (`lite_500`):** `0061_subscription_plans.sql` seeds 5 base plans (`free_trial`, `base`, `standard`, `premium`, `enterprise`); `lite_500` is enforced in Flutter `LitePlan` (`₹500/mo`, `₹5,000/yr`, `aiCredits = 0`, `aiEnabled = false`, `403 AI_DISABLED_ON_PLAN`).
