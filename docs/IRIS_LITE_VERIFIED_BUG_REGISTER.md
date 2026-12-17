# IRIS Lite — Verified Bug & Parity Register

| ID | Severity | Role / Scope | File & Line | Finding | Verification Level |
|---|---|---|---|---|---|
| **BUG-001** | **Medium** | All / RBAC Unit Tests | `test/rbac_permissions_test.dart:104, 112, 121, 123, 144` | **COMPILE ERROR:** Stale `ZoneId`, `AppPermission.ZoneView`, and `OrgMembership.ZoneRoles` fail Dart compilation. Note: `test/lite_sidebar_permission_test.dart` passed **`6/6`** tests when run independently (`task-24451`). | **TEST VERIFIED** |
| **GAP-001** | **Low** | Accounts Manager (`finance_manager`) | Web `Navbar.tsx:220` vs Flutter `lite_modules.dart:162-174` | **VERIFIED MISSING IN FLUTTER:** Web `Navbar` exposes `Team` (`/team`) to `finance_manager` (`isFieldOnly = false`), whereas Flutter `LiteModuleCatalog.modulesFor(accountsManager)` omits `LiteModule.team`. | **SOURCE VERIFIED** |
| **GAP-002** | **Info** | Subscription Seed (`lite_500`) | Web `drizzle/0061_subscription_plans.sql:42-48` vs Flutter `lite_plan.dart:5` | `0061_subscription_plans.sql` seeds `free_trial`, `base`, `standard`, `premium`, `enterprise`; `lite_500` is configured in Flutter `LitePlan` (and via DB row/later migration, not `0061`). | **SOURCE VERIFIED** |
