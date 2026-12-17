# IRIS Lite — Page Redirection, IRIS ID & Cashfree Payment Flow Audit

**Date:** 2026-12-17  
**Flutter Workspace:** `c:\Users\ADMIN\Downloads\irisapp project\fudho_app`  
**Web Reference:** `C:\Users\ADMIN\Downloads\HireIris-AI-main (1)\HireIris-AI-main\apps\web`  
**Audit Mode:** Inspection & verification (no fabricated Cashfree credentials or fake payment results).

---

## 1. Executive Findings

1. **Payment Provider Mismatch (`Cashfree` vs `Razorpay`):**
   - **Cashfree Payments is NOT present** in either `fudho_app` or `HireIris-AI/apps/web` (`0` matches across all `.dart`, `.ts`, and `.tsx` files).
   - Both applications actually implement **Razorpay** (`razorpay_flutter` in `lib/features/auth/registration_payment_screen.dart` and `/api/v1/auth/registration-payment/{order,verify,status,cancel}` + `/api/v1/billing/*` in `apps/web`).
   - **Result:** Cashfree merchant configuration, order creation, checkout, return URL, and webhook signature verification are **`BLOCKED`** until a Cashfree Merchant Account (Client ID, Client Secret, Sandbox/Prod mode) and backend Cashfree API routes are provided.
2. **IRIS ID & Authentication Ownership:**
   - **Status:** **`PASS`** (Source Verified) / **`BLOCKED`** (Live Runtime).
   - `MembershipResolver.resolve(authUserId)` (`lib/core/auth/membership_resolver.dart:65-107`) loads `GET /api/v1/auth/me` from the authenticated Supabase JWT, verifies `claimed == authUserId`, and blocks `ORGANIZATION_PENDING_APPROVAL`, `ORGANIZATION_REJECTED`, `REGISTRATION_PAYMENT_REQUIRED`, and `WEB_ACCESS_BLOCKED`.
   - `AuthGate` (`lib/features/auth/auth_gate.dart`) prevents rendering `LiteRoleHome` without an active organization membership.
3. **IRIS Lite Routes & Deep Links:**
   - **GoRouter Routes (`lib/app/router/app_router.dart:19-120`):** `/`, `/login`, `/forgot-password`, `/registration-payment`, `/registration-status`, `/select-org`, `/dashboard` (`AuthGate` → `_RoleAwareHome` → `LiteRoleHome`), `/modules`.
   - **Lite Module Navigation:** `/lite/*` URL routes do not exist as `GoRouter` paths; authenticated Lite users land on `/dashboard` (`LiteRoleHome`) and navigate via `LiteNavigator.open(...)` (`MaterialPageRoute`).
   - **Post-Login `?from=` Redirect Gap:** `app_router.dart:44-47` encodes `?from=<loc>` when redirecting to `/login`, but line `55-57` always redirects authenticated `/login` users to `AppRoutes.dashboard` instead of reading `from`.
   - **Mobile Deep Links:** No custom URI scheme (`iris://`) or App Links / Universal Links are configured in `AndroidManifest.xml` or `Info.plist` (`0` matches). Payment recovery on app resume is handled via `WidgetsBindingObserver.didChangeAppLifecycleState` (`AppLifecycleState.resumed` → `_refreshStatus(silent: true)` in `registration_payment_screen.dart:78-82`).

---

## 2. Step 12 — Scenario Test Matrix

| # | Scenario | Status | Evidence / Reason |
|---:|---|---|---|
| 1 | New IRIS Lite user login | **BLOCKED** | Requires live test credentials and backend. |
| 2 | Existing IRIS Lite user login | **BLOCKED** | Requires live test credentials. |
| 3 | Valid IRIS ID verification (`authUserId` match) | **PASS** (Unit/Source) | `membership_resolver.dart:101-107`; live `/auth/me` **BLOCKED**. |
| 4 | Invalid or expired session redirect | **PARTIAL** | `app_router.dart:44-47` redirects unauthenticated users to `/login?from=...`; live expiry **BLOCKED**. |
| 5 | Correct organisation access & isolation | **PARTIAL** | `AuthGate` + `MembershipResolver` (`auth_gate.dart:260`); live RLS **BLOCKED**. |
| 6 | Successful Cashfree payment | **BLOCKED** | Cashfree is not configured (codebase uses Razorpay). |
| 7 | Failed Cashfree payment | **BLOCKED** | Cashfree is not configured. |
| 8 | Pending Cashfree payment | **BLOCKED** | Cashfree is not configured. |
| 9 | Duplicate payment callback | **BLOCKED** | Cashfree webhook/callback routes do not exist. |
| 10 | App closed during payment | **PARTIAL** | `RegistrationPaymentScreen.didChangeAppLifecycleState` refreshes `status` on resume (Razorpay); Cashfree **BLOCKED**. |
| 11 | App reopened after payment | **PARTIAL** | `_bootstrap()` restores token from secure storage and calls `registration-payment/status`; Cashfree **BLOCKED**. |
| 12 | Refresh after successful payment | **BLOCKED** | Requires live payment flow. |
| 13 | Direct access to every protected Lite page | **PASS** (Client) | `LiteNavigator.open`, `LiteTradeBillsScreen._load`, `LitePurchaseScreen*._load` enforce persona & permission checks. |
| 14 | Unauthorized role opening restricted module | **PASS** (Client) | Verified in `lite_five_role_dashboards_test.dart`, `lite_sidebar_permission_test.dart`, `lite_role_catalog_test.dart`. |
| 15 | Logout & login with different IRIS account | **PARTIAL** | `AppState.logout()` clears local session; live multi-account switch **BLOCKED**. |

---

## 3. Remaining Blockers to Enable Cashfree & Full Deep-Link Flow
1. **Cashfree Merchant & Backend Setup:** Provide Cashfree Sandbox/Production Client ID + Client Secret (backend env only) and implement backend Cashfree order creation, status verification, and HMAC-SHA256 webhook signature verification routes (or confirm if Razorpay should remain the active gateway).
2. **Deep-Link Configuration:** Confirm the production domain / URI scheme to register in `AndroidManifest.xml` (App Links) and `ios/Runner/Info.plist` (`CFBundleURLTypes`) if external browser checkout return URLs are used.
3. **Live Test Accounts:** Provide authorised IRIS Lite accounts for live end-to-end verification.
