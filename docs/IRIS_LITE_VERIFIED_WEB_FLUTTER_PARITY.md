# IRIS Lite — Verified Web vs Flutter Parity

## 1. Organisation Admin (`organization_owner`, `organization_admin`)
| Module | Web Source | Web Assigned | Web Accessible | Lite Eligible | Flutter Source | Flutter Accessible | Result |
|---|---|---|---|---|---|---|---|
| Overview / Dashboard | `Navbar.tsx:202` (`/dashboard`) | YES | YES | YES | `lite_modules.dart:107` | YES | **VERIFIED MATCH** |
| Projects & Sites | `Navbar.tsx:204-205` (`/projects`, `/sites`) | YES | YES | YES | `lite_modules.dart:108-109` | YES | **VERIFIED MATCH** |
| Team | `Navbar.tsx:220` (`/team`) | YES | YES | YES | `lite_modules.dart:110` | YES | **VERIFIED MATCH** |
| Operations / Daily Logs | `Navbar.tsx:203` (`/operations`, `/sites/[siteId]`) | YES | YES | YES | `lite_modules.dart:112` | YES | **VERIFIED MATCH** |
| Drawings | `/projects/[projectId]` documents | YES | YES | YES | `lite_modules.dart:111` | YES | **VERIFIED MATCH** |
| Plan & Billing | `Navbar.tsx:293` (`/plan`, `/billing`) | YES | YES | YES | `lite_navigator.dart:80-82` | YES | **VERIFIED MATCH** |
| Trade Bills / Purchase / Storage / Weekly Reports / Learning / Calculators | `Navbar.tsx:206-216` (gated) + Lite modules | Role-gated | Role-gated | Plan-gated | `lite_modules.dart:113-124` | YES (18 total) | **VERIFIED EXTRA IN FLUTTER** *(Lite-specific mobile modules: Learning, Calculators, Purchase/Storage Weekly & Monthly)* |

## 2. Design Team (`architect_design_engineer`)
- **Matched:** `overview`, `projects`, `sites`, `drawings`, `dailyLogs` (read-only), `settings` (`ProfileScreen`).
- **Blocked on Both Web & Flutter:** `Finance` / `Trade Bills`, `Procurement` / `Purchase`, `Workforce`, `Claims`, `Plan/Billing` (**VERIFIED MATCH** on financial isolation).
- **Flutter-Only Lite Modules:** `learning`, `calculators`, `storageManagement`, `storageWeeklyReports`, `storageMonthlyReports` (**VERIFIED EXTRA IN FLUTTER**).

## 3. Project Manager (`project_manager`, `main_engineer_project_manager`)
- **Normalization:** Web `roles.ts:104-106` maps `'Main Engineer / Project Manager'` & `'Project Manager'` -> `project_manager`; Flutter `lite_persona.dart:52-54` also maps `main_engineer_project_manager` -> `project_manager` (**VERIFIED MATCH**).
- **Finance Gating:** Web `project-permissions.ts:123-135` excludes `project_manager` from `/finance/invoices` & `/finance/bills` (`CLIENT_INVOICE_VIEW_ROLES`, `SUPPLIER_BILL_VIEW_ROLES`), while allowing `budget` & `procurement`. Flutter `rbac_permissions.dart:268-298` omits `finance.*` by default and `lite_navigator.dart:41-55` gates `tradeBills`/`purchase*` behind `financeBudgetView`, `financeInvoiceCreate`, `financeInvoiceReview`, `financeInvoiceApprove` (**VERIFIED MATCH** on default restriction).

## 4. Accounts Manager (`finance_manager`)
- **Matched:** `overview`, `projects`, `sites`, `tradeBills` (`/finance/*`), `purchaseManagement` (`/procurement`), `settings` (`ProfileScreen`) (**VERIFIED MATCH**).
- **Web vs Flutter Difference:** Web `Navbar.tsx:220` shows `Team` (`/team`) to `finance_manager` (`isFieldOnly = false`), whereas Flutter `lite_modules.dart:162-174` omits `LiteModule.team` (**VERIFIED MISSING IN FLUTTER**).

## 5. Site Engineer (`civil_site_engineer`)
- **Mobile-Only Policy:** Web `platform-access.ts:8-56` returns `WEB_ACCESS_BLOCKED` (`/mobile-only`) for Web browsers; Flutter `LiteRoleHome` blocks Flutter Web (**VERIFIED MATCH**).
- **Financial Isolation:** Both Web (`CLIENT_INVOICE_VIEW_ROLES`, `SUPPLIER_BILL_VIEW_ROLES`) and Flutter (`lite_modules.dart:175-193`) block Trade Bills & Purchase (**VERIFIED MATCH**).
- **Flutter Mobile Catalog (16):** Includes field-specific `siteChecks`, `headcount` (14 trades), `cementRegister`, `dailySummary`, `drawings`, `weeklyReports`, `learning`, `calculators`, `storage*` (**VERIFIED EXTRA IN FLUTTER** vs Web `/mobile-only`).
