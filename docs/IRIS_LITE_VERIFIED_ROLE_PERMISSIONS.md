# IRIS Lite — Verified Role Permissions (Web vs Flutter)

1. **Organisation Admin (`organization_owner`, `organization_admin`):**
   - **Web (`project-permissions.ts` & `Navbar.tsx`):** Full org/project/site/team/audit/plan/billing access (`canSeePlan = true`, `AUDIT_VIEW_ROLES`, `ADMIN_AND_FINANCE_ROLES`).
   - **Flutter (`lite_modules.dart:105-125`, `lite_navigator.dart:80-82`):** All 18 Lite modules + `LitePlanBillingScreen` + `ProjectPlanUpgradeScreen`.
2. **Design Team (`architect_design_engineer`):**
   - **Web (`project-permissions.ts:43-57, 137-162`):** `COST_VIEW_ROLES`, `COST_PREPARER_ROLES`, `DOCUMENT_VIEW_ROLES`, `TAKEOFF_VIEW_ROLES`, `DECISION_VIEW_ROLES`; excluded from `CLIENT_INVOICE_VIEW_ROLES`, `SUPPLIER_BILL_VIEW_ROLES`, `ADMIN_AND_FINANCE_ROLES`, `PROCUREMENT_VIEW_ROLES`, `FINANCE_AND_PM_ROLES`.
   - **Flutter (`lite_modules.dart:126-140`, `lite_navigator.dart:41-55`):** Financial modules (`tradeBills`, `purchase*`) blocked; financial KPIs stripped.
3. **Project Manager (`project_manager`, `main_engineer_project_manager`):**
   - **Web (`project-permissions.ts:35-185`):** Included in `FINANCE_AND_PM_ROLES`, `PROCUREMENT_VIEW_ROLES`, `PO_CREATE_ROLES`, `BUDGET_GENERATOR_ROLES`, `SITE_EXPENSE_VIEW_ROLES`; excluded from `CLIENT_INVOICE_VIEW_ROLES` and `SUPPLIER_BILL_VIEW_ROLES`.
   - **Flutter (`rbac_permissions.dart:268-298`, `lite_navigator.dart:41-55`):** Default `project_manager` has 0 `finance.*` keys; `tradeBills`/`purchase*` unlock only when backend assigns `financeBudgetView`, `financeInvoiceCreate`, `financeInvoiceReview`, or `financeInvoiceApprove`.
4. **Accounts Manager (`finance_manager`):**
   - **Web (`project-permissions.ts:29-40, 123-135`):** Included in `ADMIN_AND_FINANCE_ROLES`, `CLIENT_INVOICE_VIEW_ROLES`, `SUPPLIER_BILL_VIEW_ROLES`, `PROCUREMENT_VIEW_ROLES`, `FINANCE_AND_PM_ROLES`; excluded from `DECISION_VIEW_ROLES` and `AUDIT_VIEW_ROLES`.
   - **Flutter (`lite_modules.dart:162-174`):** `tradeBills` & `purchase*` enabled; `team` omitted on mobile (`VERIFIED MISSING IN FLUTTER`).
5. **Site Engineer (`civil_site_engineer`):**
   - **Web (`platform-access.ts:8-56`):** `WEB_ACCESS_BLOCKED` (`403`) on all non-mobile clients (`X-IRIS-Client: mobile` required); `isFieldOnlyUiRole = true`.
   - **Flutter (`lite_modules.dart:175-193`, `lite_role_shell.dart`):** 16 mobile-only field modules; Flutter Web blocked; `tradeBills` & `purchase*` blocked.
