# IRIS Lite — API and Permission Mapping

**API base:** `https://hire-iris-ai.vercel.app/api/v1`  
**Handlers in repo:** **185** `route.ts` files under `apps/web/app/api/v1`  
**Runtime authority:** PostgreSQL `role_permissions`  
**Test fallback catalog:** `CANONICAL_ROLE_PERMISSIONS` in `canonical-permissions.ts`

---

## Client identification

| Client | Header | Effect for Site Engineer |
|---|---|---|
| Flutter native | `X-IRIS-Client: mobile` | Allowed |
| Flutter web / browser | *(absent)* | `403 WEB_ACCESS_BLOCKED` |
| HireIris web | *(absent)* | Blocked for SE; redirects `/mobile-only` |

---

## Auth & membership

| Concern | Endpoint / mechanism |
|---|---|
| Sign-in | Supabase Auth (Flutter primary); `POST /auth/login` (server path) |
| Session profile | `GET /auth/me` |
| Permissions refresh | `GET /me/permissions?organizationId=` |
| Registration fee | `/auth/registration-payment/*` (₹500 / 50000 paise) |
| Logout | `POST /auth/logout` |

---

## Permission highlights by Lite role

### Organisation Admin (`organization_admin` / owner)

Broad org + project + finance + procurement + workers manage. Includes `organization.settings.edit`, audit, design approve, budget generate, PO approve.

### Design Team (`architect_design_engineer`)

Design/document/takeoff/spec/estimate prepare permissions. **No** finance invoice/payment create. **No** site attendance/photo upload set in catalog.

### Project Manager (`project_manager`)

Delivery + site ops + many finance **view** and some approve paths + workers manage + design approve. Trade bill / purchase UI in Flutter still gated by live permission checks.

### Accounts Manager (`finance_manager`)

Finance invoices/bills/payments/petty cash/wages + claim verify + cost view/export. Limited site execution permissions.

### Site Engineer (`civil_site_engineer`)

Site execution: daily reports, photos, attendance view, stock count, materials view, issues/RFIs, design/document view. Expense receipt upload exists in catalog — **Flutter must still hide Trade Bills / org finance KPIs**.

---

## Module → API family map (authorized use only)

| Flutter module | Primary API families |
|---|---|
| Projects / Sites | `/projects`, `/sites`, members |
| Drawings | `/projects/{id}/documents`, versions |
| Daily logs | `/sites/{id}/daily-reports` |
| Headcount | `/sites/{id}/attendance` (+ related) |
| Cement / materials | `/sites/{id}/materials`, stock count |
| Photos | `/sites/{id}/photos` |
| Inspections / site checks | `/sites/{id}/inspections` |
| Weekly / export reports | `/sites/{id}/reports/export` |
| Trade bills | Finance bills/claims routes (role-gated) |
| Purchase | `/procurement`, project purchase-orders |
| Notifications | Existing notification/inbox endpoints used by app (if any) + local messaging |
| Plan billing | org settings, billing, plan invoices |
| AI | `/ai/*` → expect `403 AI_DISABLED_ON_PLAN` on Lite |

---

## Plan module gates (web)

From org settings + subscription plan flags:

- `module_finance`
- `module_procurement`
- `module_subcontractor`
- Org setting `advancedFinanceModules`

Navbar hides links when plan modules are false; APIs still enforce.

---

## Error codes mobile must handle

| Code | User handling |
|---|---|
| `WEB_ACCESS_BLOCKED` | Mobile-only message; sign out on web |
| `AI_DISABLED_ON_PLAN` | Hide AI; IrisMessages |
| `FORBIDDEN_FINANCIAL_ACCESS` | Financial blocked copy |
| `ORGANIZATION_PENDING_APPROVAL` / `REJECTED` | Registration status screens |
| `REGISTRATION_PAYMENT_REQUIRED` | Payment screen |
| `PLAN_MODULE_NOT_INCLUDED` / `PLAN_LIMIT_REACHED` | Plan messaging |
| `401` | Session expired → re-auth |

Central mapping: `IrisMessages.fromFailure` + `AppFailure` hierarchy.
