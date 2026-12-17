# IRIS Lite — Web vs Flutter Role Comparison

**Web Reference Status:** `BLOCKED` (`HireIris-AI` Next.js source repository not present in workspace).  
**Flutter Baseline:** Independently verified from `lib/features/lite/lite_modules.dart`, `lib/features/lite/lite_navigator.dart`, `lib/features/lite/lite_persona.dart`, and `lib/core/auth/rbac_permissions.dart`.

## Role 1 — Organisation Admin (`organization_owner` / `organization_admin`)
| Module | Web Assigned | Web Accessible | Lite Eligible | Flutter Available | Flutter Accessible | Result |
|---|---|---|---|---|---|---|
| `overview`, `projects`, `sites`, `team`, `drawings`, `dailyLogs`, `weeklyReports`, `tradeBills`, `learning`, `calculators`, `notifications`, `settings` (`LitePlanBillingScreen`), `purchaseManagement`, `storageManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `storageWeeklyReports`, `storageMonthlyReports` (18 modules) | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | YES (18) | YES (18) | **`NOT VERIFIED`** *(Web source absent)* |

## Role 2 — Design Team (`architect_design_engineer`)
| Module | Web Assigned | Web Accessible | Lite Eligible | Flutter Available | Flutter Accessible | Result |
|---|---|---|---|---|---|---|
| `overview`, `projects`, `sites`, `drawings`, `dailyLogs`, `learning`, `calculators`, `notifications`, `settings` (`ProfileScreen`), `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports` (12 modules) | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | YES (12) | YES (12) | **`NOT VERIFIED`** |
| `tradeBills`, `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports` | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | Blocked by role | NO | **`NOT VERIFIED`** *(Flutter blocks cleanly)* |

## Role 3 — Project Manager (`project_manager` / `main_engineer_project_manager`)
| Module | Web Assigned | Web Accessible | Lite Eligible | Flutter Available | Flutter Accessible | Result |
|---|---|---|---|---|---|---|
| Default 14 non-financial modules (`overview`, `projects`, `sites`, `team`, `drawings`, `dailyLogs`, `weeklyReports`, `learning`, `calculators`, `notifications`, `settings`, `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports`) | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | YES (14) | YES (14) | **`NOT VERIFIED`** |
| 4 financial modules (`tradeBills`, `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`) | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | Permission-gated | Only if `financeBudgetView` / `financeInvoiceCreate` / `financeInvoiceReview` / `financeInvoiceApprove` | **`NOT VERIFIED`** |

## Role 4 — Accounts Manager (`finance_manager`)
| Module | Web Assigned | Web Accessible | Lite Eligible | Flutter Available | Flutter Accessible | Result |
|---|---|---|---|---|---|---|
| `overview`, `projects`, `sites`, `weeklyReports`, `tradeBills`, `purchaseManagement`, `purchaseWeeklyReports`, `purchaseMonthlyReports`, `notifications`, `settings` (10 modules) | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | YES (10) | YES (10) | **`NOT VERIFIED`** |

## Role 5 — Site Engineer (`civil_site_engineer`)
| Module | Web Assigned | Web Accessible | Lite Eligible | Flutter Available | Flutter Accessible | Result |
|---|---|---|---|---|---|---|
| `overview`, `projects`, `sites`, `siteChecks`, `headcount`, `cementRegister`, `dailySummary`, `drawings`, `weeklyReports`, `learning`, `calculators`, `notifications`, `settings`, `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports` (16 modules) | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | YES (16, mobile-only; Web blocked) | YES (16) | **`NOT VERIFIED`** |
| `tradeBills`, `purchase*` | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | Blocked by role | NO | **`NOT VERIFIED`** *(Flutter blocks cleanly)* |
