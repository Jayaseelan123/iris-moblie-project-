# IRIS Lite — Complete Mobile Functionality & Page Redirect Verification

**Scope:** Flutter Mobile Application ONLY (`fudho_app`) — All 5 IRIS Lite Roles  
**Plan:** `lite_500` (`₹500/mo`, `₹5,000/yr`, `0` AI credits, `aiEnabled = false`, `403 AI_DISABLED_ON_PLAN`)

---

## A. Role Inventory (`lib/features/lite/lite_modules.dart`)

| Role | Role IDs | Landing Dashboard | Top-Level `LiteModule`s | Bottom Tabs |
|---|---|---|---|---:|
| **Organisation Admin** | `organization_owner`, `organization_admin` | `LiteOrgAdminDashboard` | **18** (`overview`, `projects`, `sites`, `team`, `drawings`, `dailyLogs`, `weeklyReports`, `tradeBills`, `learning`, `calculators`, `notifications`, `settings`→`LitePlanBillingScreen`, `purchase*`×3, `storage*`×3) | 5 |
| **Design Team** | `architect_design_engineer` | `LiteDesignDashboard` | **12** (`overview`, `projects`, `sites`, `drawings`, `dailyLogs` read-only, `learning`, `calculators`, `notifications`, `settings`→`ProfileScreen`, `storage*`×3) | 5 |
| **Project Manager** | `project_manager`, `main_engineer_project_manager` | `LiteProjectManagerDashboard` | **14** non-financial + up to **4** permission-gated (`tradeBills` via `financeInvoice*`; `purchase*`×3 via `financeBudgetView`/`procurement*`) | 5 |
| **Accounts Manager** | `finance_manager` | `LiteAccountsDashboard` | **11** (`overview`, `projects`, `sites`, `team` view-only, `weeklyReports`, `tradeBills`, `purchase*`×3, `notifications`, `settings`→`ProfileScreen`) | 5 |
| **Site Engineer** | `civil_site_engineer` | `LiteSiteEngineerDashboard` (mobile-only) | **16** (`overview`, `projects`, `sites`, `siteChecks`, `headcount`, `cementRegister`, `dailySummary`, `drawings`, `weeklyReports`, `learning`, `calculators`, `notifications`, `settings`→`ProfileScreen`, `storage*`×3) | 5 |

---

## B. Page & Route Inventory (`lib/app/router/app_router.dart` & `lite_navigator.dart`)

- **GoRouter Routes (10):** `/`, `/login`, `/forgot-password`, `/registration-payment`, `/registration-status`, `/select-org`, `/dashboard`, `/modules`, `/lite`, `/lite/:section` (covers all 22 `LiteModule` slugs through `AuthGate` + `LiteNavigator.open`).
- **Nested Subpages:** `ManualCheckScreen`, `ProjectPlanUpgradeScreen`, `DrawingViewerScreen`, `SitePhotoVerificationScreen`, `WeeklyReportWizardScreen`, `NewTradeBillWithEvidenceScreen`, `SiteApprovalDetailScreen`, 6 calculator screens (`LengthDiagonalCalculatorScreen`, `AreaCalculatorScreen`, `VolumeCalculatorScreen`, `ConcreteConstructionScreen`, `WeightMaterialScreen`, `IndianUnitConverterScreen`), `CivilSiteChecksHubScreen`, `ConstructionLearningScreen`.

---

## C & D. Functionality & Redirect Verification

| Role | Source / Page | Action / Functionality | Expected Destination / Behavior | Actual Result | Status |
|---|---|---|---|---|---|
| All | `SplashScreen` (`/`) | Startup session check | `/dashboard` (authed) or `/login` (unauthed) | `context.go(...)` after `sessionRestoreFuture` | **PASS** (Source) |
| All | `LoginScreen` (`/login?from=...`) | Valid sign-in | Sanitized `?from=` or `/dashboard` | `AppRoutes.sanitizeRedirectTarget(from)` | **FIXED** |
| All | `AuthGate` | IRIS ID & org verification | Validate `claimed == authUserId`, block pending/rejected/`WEB_ACCESS_BLOCKED` | Enforced in `membership_resolver.dart` & `auth_gate.dart` | **PASS** (Source) / **BLOCKED** (Live) |
| Admin | `LiteOrgAdminDashboard` | Open all 18 modules + `LitePlanBillingScreen` + `ProjectPlanUpgradeScreen` | Role-authorized screens | Verified in `lite_org_admin_dashboard_test.dart` & `lite_plan_billing_test.dart` | **PARTIAL** (Live `BLOCKED`) |
| Design | `LiteDesignDashboard` | Drawings + viewer; Trade Bills / Purchase | Drawings open; financial modules blocked | `LiteNavigator` & `LiteModuleCatalog` block finance | **PASS** (Client) |
| PM | `LiteProjectManagerDashboard` | `project_manager` / `main_engineer_project_manager`; granular `finance*` | Normalized to `project_manager`; `tradeBills` vs `purchase*` gated separately | Verified in `lite_role_catalog_test.dart` & `lite_sidebar_drawer.dart` | **PASS** (Client) |
| Accounts | `LiteAccountsDashboard` | `Team` (view-only) + `Trade Bills` + `Purchase*` | `UsersScreen` (no invite) + `LiteTradeBillsScreen` + `LitePurchaseScreen*` | Verified in `lite_role_catalog_test.dart` & `lite_trade_bills_test.dart` | **PARTIAL** (Live `BLOCKED`) |
| Site Eng | `LiteSiteEngineerDashboard` | Mobile vs Flutter Web; 16 field modules | Web blocked; mobile opens 14-trade Headcount, Cement `O+R-U`, Live Photos | Verified in `lite_five_role_dashboards_test.dart` & `site_photo_verification_test.dart` | **PARTIAL** (Live `BLOCKED`) |
| Eligible | `RegistrationPaymentScreen` | Cashfree Checkout & Return | Cashfree return → verified backend status | **Not implemented** (Razorpay `razorpay_flutter` is used) | **NOT IMPLEMENTED / BLOCKED** |

---

## E, F, G & H. Navigation, Security, Corrections & Blockers

- **Corrections Implemented:**
  1. `lib/app/router/app_router.dart`: Added `/lite` and `/lite/:section` mappings for all Lite modules through `AuthGate` + `LiteNavigator.open`, plus `AppRoutes.sanitizeRedirectTarget`.
  2. `lib/features/auth/login_screen.dart`: Restored `?from=` redirect target via `AppRoutes.sanitizeRedirectTarget`.
  3. `lib/features/lite/lite_sidebar_drawer.dart`: Fixed `tour_drawer_overview` `GlobalKey` collision (`attachTourKey = ModalRoute.of(context)?.isCurrent ?? true`) and removed `reportView` leak on `purchaseWeeklyReports`/`purchaseMonthlyReports`.
  4. `android/app/src/main/AndroidManifest.xml` & `ios/Runner/Info.plist`: Added `iris://` deep-link scheme.
- **Security:** `service_role` absent from `lib/**/*.dart`; `lite_500` AI disabled (`403 AI_DISABLED_ON_PLAN`).
- **Remaining Blockers:** Live backend `/auth/me`, live CRUD persistence, Cashfree merchant setup (currently Razorpay), and physical Android/iOS device testing remain **BLOCKED** without live role credentials, Cashfree credentials, and a connected mobile device.
