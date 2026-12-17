# IRIS Lite — Permission & Subscription Audit

- **Plan (`lib/core/lite/lite_plan.dart`):** `planId = 'lite_500'`, `monthlyLabel = '₹500'`, `annualLabel = '₹5,000'`, `aiCredits = 0`, `aiEnabled = false`.
- **AI Enforcement:** `LitePlan.isAiDisabledOnPlan` and `AppFailure` (`403 AI_DISABLED_ON_PLAN`) verified in `lite_prompt3_security_offline_test.dart`.
- **Role-Based Access (`lib/core/auth/rbac_permissions.dart` & `lib/features/lite/lite_modules.dart`):**
  - `organization_owner` / `organization_admin`: Full 18 Lite modules + `LitePlanBillingScreen` + `ProjectPlanUpgradeScreen`.
  - `architect_design_engineer`: `tradeBills` and `purchase*` blocked; financial KPIs hidden.
  - `project_manager` (`main_engineer_project_manager`): `isFinancial` modules stripped unless `financeBudgetView`, `financeInvoiceCreate`, `financeInvoiceReview`, or `financeInvoiceApprove` is granted.
  - `finance_manager`: `tradeBills` and `purchase*` enabled; field engineering modules excluded.
  - `civil_site_engineer`: `tradeBills` and `purchase*` blocked; Flutter Web blocked (`persona.mobileOnly && runningOnWeb`).
- **Server-Side Enforcement:** **`BLOCKED` / `NOT VERIFIED`** without live credentials and backend source.
