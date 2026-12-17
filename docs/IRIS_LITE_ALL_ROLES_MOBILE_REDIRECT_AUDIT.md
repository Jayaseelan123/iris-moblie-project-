# IRIS Lite — Complete Role-Wise Mobile Redirect Exploration Audit

**Scope:** Flutter Mobile Application ONLY (`fudho_app`) — All 5 IRIS Lite Roles  
**Mode:** **AUDIT ONLY — ZERO CODE CHANGES**

---

## 1. Existing Routing Architecture & Files Inspected
- `lib/main.dart`: `MaterialApp.router` wired to `goRouterProvider`.
- `lib/app/router/app_router.dart`: `GoRouter` routes (`/`, `/login`, `/forgot-password`, `/registration-payment`, `/registration-status`, `/select-org`, `/dashboard`, `/modules`, `/lite`, `/lite/:section`), `_isProtectedLocation`, and `_RoleAwareHome`.
- `lib/features/auth/splash_screen.dart:42-57`: Awaits `AppBootstrap.sessionRestoreFuture` (4s timeout), then `context.go(hasSession ? AppRoutes.dashboard : AppRoutes.login)`.
- `lib/features/auth/login_screen.dart:246-315`: Calls `appState.login(...)`; routes to `widget.returnTo` / `AppRoutes.dashboard`, `RegistrationPaymentScreen` (`REGISTRATION_PAYMENT_REQUIRED`), or `RegistrationStatusScreen` (`ORGANIZATION_PENDING_APPROVAL` / `ORGANIZATION_REJECTED`).
- `lib/features/auth/auth_gate.dart:44-310`: Enforces registration payment gate, `refreshMemberships()` (`GET /api/v1/auth/me` via `MembershipResolver.resolve`), `WEB_ACCESS_BLOCKED`, and `Organisation access unavailable`.
- `lib/core/auth/membership_resolver.dart:65-107`: Validates `claimed == authUserId` before accepting organization memberships.
- `lib/features/lite/lite_persona.dart:43-78`: Normalizes role IDs (`main_engineer_project_manager` → `project_manager`) and resolves `LitePersona`.
- `lib/features/lite/lite_role_shell.dart:47-95`: `LiteRoleHome` blocks `persona.mobileOnly && runningOnWeb` (Site Engineer on Flutter Web) and renders `LiteRoleShell` with role-specific dashboards.
- `lib/features/lite/lite_navigator.dart:34-108` & `lib/features/lite/lite_modules.dart:103-262`: Role- & permission-gated module navigation (`LiteNavigator.open`).
- `android/app/src/main/AndroidManifest.xml:34-39` & `ios/Runner/Info.plist:75-85`: `iris://` deep-link scheme configured.

---

## 2. Redirect Source-to-Destination Table

| Source Event | Current Destination | Expected IRIS Lite Destination | Role | Guard | Result |
|---|---|---|---|---|---|
| **App Launch** | `SplashScreen` (`/`) → `/dashboard` or `/login` (`splash_screen.dart:56`) | `/dashboard` (authed) or `/login` (unauthed) | All | `AppBootstrap.sessionRestoreFuture` + `GoRouter` | **PASS** (Source) |
| **Login Success** | `LoginScreen` → `context.go(AppRoutes.dashboard)` (`login_screen.dart:261`) → `AuthGate` → `LiteRoleHome` | Role-specific `LiteRoleHome` (or `?from=` if redirected) | All | `AuthGate` + `MembershipResolver` (`authUserId` check) | **PARTIAL** *(Note: `LoginScreen` ignores `?from=` query param when `widget.returnTo == null`)* |
| **Session Restore** | `SplashScreen` → `/dashboard` → `AuthGate` → `LiteRoleHome` | Role-specific `LiteRoleHome` | All | `AuthGate._checkAccessGates()` | **PASS** (Source) / **BLOCKED** (Live) |
| **Module Selection** | `LiteNavigator.open` → role/permission-gated `MaterialPageRoute` | Authorized Lite screen (`LiteModule`) | Role-specific | `LiteModuleCatalog.authorizedModules` + screen `_load()` | **PASS** (Client) |
| **Cashfree Payment Success / Failure / Pending** | Not implemented (`RegistrationPaymentScreen` uses **Razorpay**) | Verified Cashfree return → Lite overview / plan / status | Eligible roles | Backend payment verify + `REGISTRATION_PAYMENT_REQUIRED` | **BLOCKED** *(Cashfree not configured; Razorpay used)* |
| **Unauthorized Access** | `LiteNavigator.open` blocks + shows `IrisMessages.moduleUnavailable`; `AuthGate` blocks `WEB_ACCESS_BLOCKED` & missing org | Blocked within IRIS Lite / Login | Role-specific | `LiteModuleCatalog`, `LiteNavigator`, `LiteRoleHome`, `AuthGate` | **PASS** (Client) / **BLOCKED** (Live API) |
| **Logout** | `AppState.logout()` clears session → `/login` | `/login` | All | `GoRouter` protected route guard | **PASS** (Source) / **BLOCKED** (Live) |

---

## 3. Five-Role Destination Summary
1. **Organisation Admin (`organization_owner`, `organization_admin`):** `LiteRoleHome` → `LiteOrgAdminDashboard` (18 Lite modules + `LitePlanBillingScreen`).
2. **Design Team (`architect_design_engineer`):** `LiteRoleHome` → `LiteDesignDashboard` (12 non-financial modules; Trade Bills & Purchase blocked).
3. **Project Manager (`project_manager`, `main_engineer_project_manager`):** `LiteRoleHome` → `LiteProjectManagerDashboard` (14 non-financial modules + granular `finance*`/`procurement*` modules).
4. **Accounts Manager (`finance_manager`):** `LiteRoleHome` → `LiteAccountsDashboard` (11 modules incl. `Trade Bills`, `Purchase*`, view-only `Team`).
5. **Site Engineer (`civil_site_engineer`):** `LiteRoleHome` → `LiteSiteEngineerDashboard` on native mobile (16 field modules; Flutter Web blocked via `persona.mobileOnly && runningOnWeb`).

---

## 4. Identified Issue & Remaining Blockers
- **Issue Found (No Code Modified):** In `lib/features/auth/login_screen.dart:261`, `LoginScreen` calls `context.go(AppRoutes.dashboard)` unconditionally when `widget.returnTo == null`, bypassing any `?from=/lite/...` query parameter set by `GoRouter.redirect`.
- **Blockers:** Live runtime redirect testing across all 5 roles, live session expiry, and Cashfree payment return verification remain **`BLOCKED`** without live role test accounts, a connected mobile device, and Cashfree merchant/backend setup.
