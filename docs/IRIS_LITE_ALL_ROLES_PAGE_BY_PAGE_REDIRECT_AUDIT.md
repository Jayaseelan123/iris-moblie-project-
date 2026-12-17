# IRIS Lite — Complete Page-by-Page Redirect Exploration & Audit

**Scope:** Flutter Mobile Application ONLY (`fudho_app`) — All 5 IRIS Lite Roles  
**Mode:** **AUDIT ONLY — ZERO CODE CHANGES**

---

## Section A — Common Architecture
- **Router (`lib/main.dart`, `lib/app/router/app_router.dart`):** `MaterialApp.router` wired to `goRouterProvider` (`/` Splash, `/login`, `/forgot-password`, `/registration-payment`, `/registration-status`, `/select-org`, `/dashboard`, `/modules`, `/lite`, `/lite/:section`).
- **Splash & Session Restore (`lib/features/auth/splash_screen.dart:42-57`):** Awaits `AppBootstrap.sessionRestoreFuture` (4s timeout), then calls `context.go(hasSession ? AppRoutes.dashboard : AppRoutes.login)`.
- **Login & `?from=` Redirect (`lib/features/auth/login_screen.dart:256-270`, `app_router.dart:31-44`):** `AppRoutes.sanitizeRedirectTarget` validates scheme-less protected routes; `LoginScreen` restores `?from=` after login.
- **AuthGate, IRIS ID & Org Validation (`lib/features/auth/auth_gate.dart:44-310`, `lib/core/auth/membership_resolver.dart:65-107`):**
  1. Checks registration payment status (`REGISTRATION_PAYMENT_REQUIRED` → `RegistrationPaymentScreen`).
  2. Calls `refreshMemberships()` (`GET /api/v1/auth/me`), validating `claimed == authUserId`.
  3. Blocks `ORGANIZATION_PENDING_APPROVAL`, `ORGANIZATION_REJECTED`, `WEB_ACCESS_BLOCKED`, or missing org (`Organisation access unavailable`).
  4. `_RoleAwareHome` (`app_router.dart:158-179`) routes the 5 Lite roles to `LiteRoleHome(persona: persona)` and non-Lite roles to `MainNavigationShell`.
- **Deep Links:** `iris://` scheme configured in `android/app/src/main/AndroidManifest.xml:34-39` and `ios/Runner/Info.plist:75-85`.

---

## Section B — Five Role Inventories

1. **Organisation Admin (`organization_owner`, `organization_admin`):**
   - **Landing:** `LiteRoleHome` → `LiteOrgAdminDashboard`
   - **Accessible Top-Level Pages (18):** `overview`, `projects` (`LiteProjectsSitesScreen`), `sites` (`LiteProjectsSitesScreen`), `team` (`LiteTeamRolesScreen`), `drawings`, `dailyLogs`, `weeklyReports`, `tradeBills`, `learning`, `calculators`, `notifications`, `settings` (`LitePlanBillingScreen`), `purchaseManagement`, `storageManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `storageWeeklyReports`, `storageMonthlyReports`.
   - **Nested Subpages:** `ManualCheckScreen`, `ProjectPlanUpgradeScreen`, `DrawingViewerScreen`, `SitePhotoVerificationScreen`, `WeeklyReportWizardScreen`, `NewTradeBillWithEvidenceScreen`, `SiteApprovalDetailScreen`, 6 calculator screens, `CivilSiteChecksHubScreen`, `ConstructionLearningScreen`.
2. **Design Team (`architect_design_engineer`):**
   - **Landing:** `LiteRoleHome` → `LiteDesignDashboard`
   - **Accessible Top-Level Pages (12):** `overview`, `projects` (`ProjectsScreen`), `sites` (`SitesScreen`), `drawings`, `dailyLogs` (read-only), `learning`, `calculators`, `notifications`, `settings` (`ProfileScreen`), `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`.
   - **Blocked:** `tradeBills`, `purchase*`, `team`, `weeklyReports`, `LitePlanBillingScreen`.
3. **Project Manager (`project_manager`, `main_engineer_project_manager`):**
   - **Landing:** `LiteRoleHome` → `LiteProjectManagerDashboard` (both IDs normalize to `project_manager`).
   - **Accessible Top-Level Pages (14–18):** 14 non-financial (`overview`, `projects`, `sites`, `team`, `drawings`, `dailyLogs`, `weeklyReports`, `learning`, `calculators`, `notifications`, `settings` → `ProfileScreen`, `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`) + conditional `tradeBills` (`financeInvoiceCreate || Review || Approve`) + conditional `purchase*` (`financeBudgetView || procurement*`).
   - **Blocked:** `LitePlanBillingScreen`, `ProjectPlanUpgradeScreen`.
4. **Accounts Manager (`finance_manager`):**
   - **Landing:** `LiteRoleHome` → `LiteAccountsDashboard`
   - **Accessible Top-Level Pages (11):** `overview`, `projects`, `sites`, `team` (view-only), `weeklyReports`, `tradeBills`, `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `notifications`, `settings` (`ProfileScreen`).
   - **Blocked:** `drawings`, `dailyLogs`, `siteChecks`, `headcount`, `cementRegister`, `learning`, `calculators`, `storage*`, `LitePlanBillingScreen`.
5. **Site Engineer (`civil_site_engineer`):**
   - **Landing:** `LiteRoleHome` → `LiteSiteEngineerDashboard` (native mobile only; Flutter Web blocked via `persona.mobileOnly && runningOnWeb`).
   - **Accessible Top-Level Pages (16):** `overview`, `projects`, `sites`, `siteChecks`, `headcount`, `cementRegister`, `dailySummary`, `drawings`, `weeklyReports`, `learning`, `calculators`, `notifications`, `settings` (`ProfileScreen`), `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`.
   - **Blocked:** `tradeBills`, `purchase*`, `team`, `LitePlanBillingScreen`, Flutter Web.

---

## Section C & D — Page-to-Page Redirect Mapping

| No. | Role | Source Page | Navigation Action | Expected Destination | Actual Destination | Permission Check | Result |
|---:|---|---|---|---|---|---|---|
| 1 | All | `SplashScreen` (`/`) | Startup restore | `/dashboard` or `/login` | `/dashboard` or `/login` (`splash_screen.dart:56`) | **PASS** | **PASS** (Source) |
| 2 | All | `LoginScreen` (`/login?from=...`) | Valid sign-in | Sanitized `?from=` or `/dashboard` | `AppRoutes.sanitizeRedirectTarget(from)` (`login_screen.dart:267`) | **PASS** | **PASS** (Source) |
| 3 | Admin | `LiteOrgAdminDashboard` | Open any of 18 modules | `LiteNavigator.open` target | `LiteProjectsSitesScreen`, `LitePlanBillingScreen`, etc. | **PASS** | **PARTIAL** (Live `BLOCKED`) |
| 4 | Design | `LiteDesignDashboard` | Attempt `Trade Bills` / `Purchase` | Blocked (`moduleUnavailable`) | Blocked by `LiteModuleCatalog` + `LiteNavigator` | **PASS** | **PASS** (Test verified) |
| 5 | PM | `LiteProjectManagerDashboard` | Open `Trade Bills` / `Purchase` | Only if granular `finance*`/`procurement*` | `LiteNavigator` + `_load()` guards enforce | **PASS** | **PASS** (Test verified) |
| 6 | Accounts | `LiteAccountsDashboard` | Open `Team` / `Trade Bills` / `Purchase` | `UsersScreen` (view-only), `LiteTradeBillsScreen`, `LitePurchaseScreen` | `LiteNavigator.open` routes cleanly | **PASS** | **PARTIAL** (Live `BLOCKED`) |
| 7 | Site Eng | `LiteSiteEngineerDashboard` | Open on Web vs Native Mobile | Web blocked; Mobile opens 16 field modules | `LiteRoleHome` blocks Web (`lite_role_shell.dart:60`) | **PASS** | **PASS** (Test verified) |
| 8 | Eligible | `LitePlanBillingScreen` / `RegistrationPaymentScreen` | Cashfree Checkout & Return | Cashfree return → verified backend status | **Not implemented** (Razorpay used instead) | **BLOCKED** | **BLOCKED** |
| 9 | All | Any Lite screen | Back button / Sign Out | Previous Lite screen / `/login` | `Navigator.pop` / `AppState.logout()` → `/login` | **PASS** | **PARTIAL** (Live `BLOCKED`) |

---

## Section E, F & G — Final Summary
- **Total Top-Level `GoRouter` Routes:** `10` (`/`, `/login`, `/forgot-password`, `/registration-payment`, `/registration-status`, `/select-org`, `/dashboard`, `/modules`, `/lite`, `/lite/:section`).
- **Total `LiteModule` Catalog Targets:** `22` (scoped per role: Admin `18`, Design `12`, PM `14–18`, Accounts `11`, Site Engineer `16`).
- **Client-Side Redirects & Guards:** Verified via `flutter analyze` and `11/11` passing tests (`task-24771`).
- **Blocked Scenarios:** Live login, live session expiry, physical Android/iOS back-button/deep-link runtime, and **Cashfree** payment redirects remain **`BLOCKED`** (no live role credentials, no connected Android/iOS device, and Razorpay is currently configured instead of Cashfree).
