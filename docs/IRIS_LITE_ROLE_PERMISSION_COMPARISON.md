# IRIS Lite — Role Permission Comparison

**Web RBAC Source:** `BLOCKED` (`HireIris-AI` source absent).  
**Flutter RBAC Source:** `lib/core/auth/rbac_permissions.dart`, `lib/features/lite/lite_persona.dart`, `lib/features/lite/lite_modules.dart`, `lib/features/lite/lite_navigator.dart`.

- **Organisation Admin (`organization_owner`, `organization_admin`):** Full Lite catalog (18 modules) + `LitePlanBillingScreen` + `ProjectPlanUpgradeScreen`.
- **Design Team (`architect_design_engineer`):** `tradeBills` and `purchase*` blocked in `LiteModuleCatalog` and `LiteNavigator`; financial KPIs hidden in `LiteDesignDashboard`.
- **Project Manager (`project_manager` / `main_engineer_project_manager`):** Role normalization verified in `LitePersonaResolver.normalizeRoleId` (`lite_persona.dart:52-54`) and `RbacContext._normalizeRole` (`rbac_permissions.dart:170`). Default `project_manager` RBAC set (`rbac_permissions.dart:268-298`) has **0** `finance.*` keys; `LiteNavigator.open` (`lite_navigator.dart:41-55`) unlocks `isFinancial` modules only if `financeBudgetView`, `financeInvoiceCreate`, `financeInvoiceReview`, or `financeInvoiceApprove` is granted.
- **Accounts Manager (`finance_manager`):** `tradeBills` and `purchase*` enabled; engineering field modules excluded.
- **Site Engineer (`civil_site_engineer`):** `tradeBills` and `purchase*` blocked; `LiteRoleHome` blocks Flutter Web (`persona.mobileOnly && runningOnWeb`). Backend `WEB_ACCESS_BLOCKED` & RLS remain `BLOCKED` (unverified live).
