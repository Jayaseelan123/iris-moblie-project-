# IRIS Lite — Web Master Module Inventory

**Source of truth:** HireIris-AI `apps/web` (Next.js App Router)  
**Production:** https://hire-iris-ai.vercel.app  
**API:** https://hire-iris-ai.vercel.app/api/v1  
**Inventory date:** 2026-12-15  
**Method:** Static source inspection only (no invented modules).

---

## 1. Quantitative summary (actual counts)

| Asset | Count | Evidence |
|---|---:|---|
| `app/**/page.tsx` UI routes | **38** | Glob under `apps/web/app` |
| `app/api/v1/**/route.ts` API handlers | **185** | Glob under `apps/web/app/api/v1` |
| Seeded subscription plan IDs | **5** | `drizzle/0061_subscription_plans.sql` |
| Canonical tenant role IDs (non-platform) | **13** | `lib/auth/roles.ts` / `canonical-permissions.ts` |
| Top-level tenant nav link templates | **11** max | `components/Navbar.tsx` |
| Finance subnav items | **5** | `components/FinanceSubnav.tsx` |
| Project workflow subnav steps | **7** | `components/ProjectWorkflowSubnav.tsx` |
| Dashboard workspaces | **6** | `lib/dashboard/role-workspace.ts` |

---

## 2. Top-level UI routes (complete list)

Auth / onboarding / gates:

| Route | Purpose |
|---|---|
| `/` | Landing |
| `/login` | Sign-in |
| `/register` | Registration |
| `/forgot-password` | Password reset request |
| `/reset-password` | Password reset |
| `/create-team` | Organisation onboarding |
| `/invitations/accept` | Invite acceptance |
| `/pending-approval` | Org signup review pending/rejected |
| `/suspended` | Suspended subscription gate |
| `/mobile-only` | Site Engineer web denial landing |

Tenant product surfaces:

| Route | Purpose |
|---|---|
| `/dashboard` | Role-resolved workspace home |
| `/operations` | Operational rollup across sites |
| `/projects` | Project list |
| `/projects/[projectId]` | Project overview |
| `/projects/[projectId]/takeoff` | Takeoff workflow |
| `/projects/[projectId]/specifications` | Specs |
| `/projects/[projectId]/boq` | BOQ |
| `/projects/[projectId]/estimates` | Estimate & approval |
| `/projects/[projectId]/budget` | Budget & procurement |
| `/projects/[projectId]/variance` | Cost variance |
| `/sites` | Site list |
| `/sites/[siteId]` | Site detail / field operations hub |
| `/team` | Team directory (hidden for field-only roles) |
| `/approvals` | Decisions / approvals |
| `/finance/invoices` | Client invoices |
| `/finance/bills` | Supplier bills |
| `/finance/petty-cash` | Petty cash |
| `/finance/payments` | Payments |
| `/finance/claims` | Subcontractor claims |
| `/procurement` | Procurement / POs |
| `/workforce` | Workforce / wages |
| `/settings/audit-logs` | Audit logs |
| `/plan` | Plan / subscription view |
| `/plan/invoices/[invoiceId]` | Plan invoice detail |
| `/billing` | Billing / UPI restore |
| `/subcontractor` | Subcontractor portal |
| `/admin` | Platform entry (platform admins) |
| `/platform` | Super Admin console |

**There is no dedicated HireIris web page for:** Learning, Civil Calculators, Cement Register, Headcount (14-trade), Guided Tour, IRIS Lite Trade Bills wizard, Purchase/Storage Lite report packs, Profile (`/profile`), Notifications UI, top-level Drawings/Reports/Storage. Those exist as **Flutter Lite product modules** and/or as capabilities inside `/sites/[siteId]` / project documents / APIs — not as top-level web nav modules.

**Navigation shape:** HireIris web uses a **topbar** (`Navbar.tsx`), not a sidebar. Finance and project cost steps use subnavs.

**Separate thin mobile client:** HireIris also has an Expo tab shell (`apps/mobile`) — Home / Site / Updates / Alerts / Profile — distinct from the Flutter `fudho_app` IRIS Lite product.

---

## 3. Primary navigation (Navbar)

Source: `apps/web/components/Navbar.tsx`

Default tenant links (non-subcontractor):

1. Dashboard → `/dashboard`
2. Operations → `/operations`
3. Projects → `/projects`
4. Sites → `/sites`
5. Finance → `/finance/invoices` *(gated: role + `advancedFinanceModules` + plan `finance`)*
6. Procurement → `/procurement` *(gated: role + advanced finance + plan `procurement`)*
7. Workforce → `/workforce` *(gated: role + advanced finance + plan `finance`)*
8. Claims → `/finance/claims` *(gated: role + advanced finance + plan `subcontractor`)*
9. Approvals → `/approvals` *(gated: decision view roles)*
10. Team → `/team` *(hidden when `isFieldOnlyUiRole`)*
11. Audit Logs → `/settings/audit-logs` *(admin/auditor roles)*

Account menu: Plan (owner/admin only), Team (non-field), Sign out.

Subcontractor: only `/subcontractor`.

---

## 4. Nested module hierarchies

### 4.1 Project workflow

Source: `ProjectWorkflowSubnav.tsx`

1. Overview  
2. Takeoff  
3. Specifications  
4. BOQ  
5. Estimate & approval  
6. Budget & procurement  
7. Cost variance  

Visibility uses `canViewTakeoffs`, `canViewBoq`, `canViewEstimates`, `canAccessProjectCosts`.

### 4.2 Finance

Source: `FinanceSubnav.tsx`

1. Client invoices  
2. Supplier bills  
3. Petty cash  
4. Payments  
5. Subcontractor claims  

### 4.3 Site detail (`/sites/[siteId]`)

Site page is the field operations hub. Related **API** families under `/api/v1/sites/[siteId]/` include (non-exhaustive of files, but complete prefix families observed):

- `today`, `updates`, `progress`, `dashboard`
- `daily-reports` (+ generate/confirm)
- `attendance`, `workers`
- `photos` (+ download)
- `materials` (+ catalog)
- `expenses` (+ approve/settle/receipt)
- `inspections`, `issues`, `rfis`
- `decisions` (+ evidence/review/decide)
- `members`, `search`, `weather`, `voice`
- `reports/export`

---

## 5. Role → dashboard workspace mapping

Source: `lib/dashboard/role-workspace.ts`

| Canonical role ID | Display label | Web workspace |
|---|---|---|
| `organization_owner` | Organization Owner | `admin` |
| `organization_admin` | Organization Admin | `admin` |
| `promoter_developer` | Promoter / Developer | `management` |
| `auditor_client` | Auditor / Client | `management` |
| `project_manager` | Main Engineer / Project Manager | `project-manager` |
| `architect_design_engineer` | Architect / Design Engineer | `project-manager` |
| `civil_site_engineer` | Site Engineer | `site-engineer` |
| `site_supervisor` | Site Supervisor | `site-engineer` |
| `qa_qc_engineer` | QA/QC Engineer | `site-engineer` |
| `contractor` | Subcontractor | `site-engineer` *(nav replaced by portal)* |
| `safety_officer` | Safety Officer | `safety-officer` |
| `finance_manager` | Finance/Admin | `finance` |
| `procurement_manager` | Procurement Manager | `finance` |

**IRIS Lite five-role product set** (Flutter) maps to a subset of these:

| Lite persona | Canonical IDs |
|---|---|
| Organisation Admin | `organization_owner`, `organization_admin` |
| Design Team | `architect_design_engineer` |
| Project Manager | `project_manager` |
| Accounts Manager | `finance_manager` |
| Site Engineer | `civil_site_engineer` |

---

## 6. Subscription plans (seeded)

Source: `drizzle/0061_subscription_plans.sql`

| Plan ID | Name | Monthly ₹ | Yearly ₹ | Projects | Sites | Users | AI credits/mo | Finance | Procurement | Subcontractor |
|---|---|---:|---:|---:|---:|---:|---:|---|---|---|
| `free_trial` | Free Trial | 0 | 0 | 1 | 2 | 5 | 150 | YES | YES | YES |
| `base` | Base | 3000 | 30000 | 2 | 4 | 8 | 600 | NO | NO | NO |
| `standard` | Standard | 10000 | 100000 | 10 | 25 | 30 | 2500 | YES | YES | YES |
| `premium` | Premium | 25000 | 250000 | 30 | 80 | 100 | 7000 | YES | YES | YES |
| `enterprise` | Enterprise | custom | custom | custom | custom | custom | custom | YES | YES | YES |

### Critical Lite finding

- **No `lite_500` row** exists in the seeded HireIris plan catalog.
- Flutter `LitePlan.planId = 'lite_500'` with ₹500 / ₹5,000 and `aiCredits = 0` is a **mobile product constant** (`lib/core/lite/lite_plan.dart`), not a seeded web plan.
- **₹500** does exist as the **one-time registration fee** (`REGISTRATION_FEE_PAISE = 50000` in `lib/registration-payment/constants.ts`), separate from subscription plans.
- Closest seeded low-tier plan is **`base`** (₹3,000/mo, advanced finance modules off).

Platform Super Admins can create/edit plan rows dynamically; a live `lite_500` may exist only if created in production DB — **not present in repo seed**.

---

## 7. Site Engineer web access block

Sources:

- `lib/auth/platform-access.ts` (`WEB_ACCESS_BLOCKED`)
- Wired into `/api/v1/auth/login`, `/api/v1/auth/me`, authorization engine
- UI: `/mobile-only`
- Flutter: `X-IRIS-Client: mobile` header on native; `LitePersona.siteEngineer.mobileOnly`

Policy: `civil_site_engineer` denied on non-mobile clients.

---

## 8. API surface (prefix families)

Top-level `/api/v1` families include: `auth`, `organizations`, `projects`, `sites`, `me`, `ai`, `platform`, `subcontractor`, plus nested project/site resources listed above. **185** `route.ts` handlers total.

Authorization: PostgreSQL `role_permissions` is runtime authority; `CANONICAL_ROLE_PERMISSIONS` is test/fallback catalog only.

---

## 9. Implementation status notes

| Area | Status in web source |
|---|---|
| Auth + org lifecycle | Implemented |
| Dashboard workspaces | Implemented |
| Projects + cost workflow | Implemented |
| Sites + field APIs | Implemented |
| Finance / procurement / workforce | Implemented (plan + org setting gated) |
| Platform Super Admin | Implemented |
| Mobile-only Site Engineer gate | Implemented |
| Dedicated Learning / Calculators pages | **Not in web app routes** |
| Seeded `lite_500` plan | **Not in repo seed** |

---

## 10. Related documents

- Role specs: `IRIS_LITE_*_SPEC.md`
- Mapping: `IRIS_LITE_FUNCTIONALITY_MAPPING.md`, `IRIS_LITE_API_AND_PERMISSION_MAPPING.md`
- Mobile UX: `IRIS_LITE_MOBILE_UI_UX_PLAN.md`
