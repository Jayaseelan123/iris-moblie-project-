# IRIS Lite — Functionality Mapping (Web ↔ Flutter)

Maps HireIris web surfaces to Flutter Lite modules.  
**Rule:** Web is content/business reference; Flutter is mobile presentation. Items marked **Flutter-only** have no dedicated HireIris `page.tsx`.

---

## Cross-role mapping table

| Capability | Web reference | Flutter Lite module / screen | Org Admin | Design | PM | Accounts | Site Eng |
|---|---|---|---|---|---|---|---|
| Dashboard | `/dashboard` | Role dashboards under `dashboards/` | Y | Y | Y | Y | Y |
| Operations rollup | `/operations` | `operations` → `OperationsScreen` (Org Admin / PM) | Y | N | Y | N | N |
| Projects / Zones | `/projects` | `projects` / `LiteProjectsSitesScreen` | Y | Y | Y | Y | Y |
| Project cost workflow | takeoff…variance | Not full Lite parity | web-deep | web-deep | web-deep | view | N |
| Sites | `/sites`, `/sites/[id]` | `sites` + site ops screens | Y | Y* | Y | Y | Y |
| Team | `/team` | `team` | Y | N | Y | N | N (field-only) |
| Drawings / docs | project documents APIs | `drawings` | Y | Y | Y | N | Y |
| Daily logs / DPR | site daily-reports APIs | `dailyLogs` / `dailySummary` | Y | Y (RO) | Y | N | Y |
| Photos + GPS | site photos APIs | `SitePhotoVerificationScreen` | via ops | limited | Y | N | Y |
| Headcount 14 trades | attendance APIs | `headcount` | N catalog | N | N | N | Y |
| Cement register | materials/stock APIs | `cementRegister` | N catalog | N | N | N | Y |
| Site checks | inspections APIs + learning | `siteChecks` / ManualCheck | N | N | N | N | Y |
| Weekly reports | reports/export | `weeklyReports` | Y | N | Y | Y | Y |
| 14-day / monthly / enterprise reports | export APIs | `reporting/*` | Y | — | Y | — | — |
| Trade bills | finance bills/claims | `tradeBills` | Y | N | gated | Y | N |
| Purchase | `/procurement` | `purchaseManagement` + reports | Y | N | gated | Y | N |
| Storage | materials/docs storage | `storageManagement` + reports | Y | Y | Y | N | Y |
| Finance suite | `/finance/*` | Trade bills + purchase only (Lite) | gated | N | gated | Y | N |
| Approvals | `/approvals` | Partial via workflows | Y | limited | Y | limited | limited |
| Learning | *(none)* | `learning` | Y | Y | Y | N | Y |
| Calculators | *(none)* | `calculators` | Y | Y | Y | N | Y |
| Notifications | *(no dedicated page)* | `notifications` | Y | Y | Y | Y | Y |
| Plan / billing | `/plan`, `/billing` | `LitePlanBillingScreen` | Y | N | N | N | N |
| Audit logs | `/settings/audit-logs` | Full ERP screen (outside Lite tabs) | Y | N | limited | limited | N |
| Profile | account menu | Profile / settings | Y | Y | Y | Y | Y |
| Web block | `/mobile-only` | AuthGate + LiteRoleHome | N/A | N/A | N/A | N/A | BLOCK |

\* Design Team site access depends on membership; web `SITE_VIEW_ROLES` does not include architect.

---

## Workflow parity notes

### Drawings
Web documents + versions → Flutter `LiteDrawingsScreen` + drawing viewer. Must keep superseded warning string exact.

### Cement
Closing = Opening + Received − Used; reject negative. Flutter enforces locally; persist via existing site materials/stock endpoints.

### Headcount
14 aggregate trades; no worker PII in Lite UI even if `workers.view` exists for SE.

### Photos
Live camera, GPS, timestamp, SHA-256, storage upload — Flutter verification engine; backend confirms verification.

### Trade bills
Flutter wizard ≠ web page name; map to supplier bill / claim APIs carefully — do not invent endpoints.

---

## Subscription eligibility mapping

| Expected Lite rule (product) | Repo evidence |
|---|---|
| Plan id `lite_500` | Flutter constant only; **not** in SQL seed |
| ₹500 / ₹5,000 | Flutter labels; web seed uses other prices |
| AI disabled / 0 credits | Flutter `LitePlan.aiEnabled=false`; web AI gated by plan credits; respect `AI_DISABLED_ON_PLAN` |
| Unlimited projects/sites/users | **Not** in seeded plans (even `base` is limited) — treat as product intent pending Super Admin plan row |
| Registration ₹500 | Confirmed one-time fee (`REGISTRATION_FEE_PAISE`) |

---

## Status legend for implementation

- **PARITY:** Mobile covers authorized web capability via existing APIs  
- **PARTIAL:** Mobile subset or alternate UX  
- **FLUTTER-ONLY:** No HireIris page; keep as Lite value-add  
- **WEB-DEEPER:** Web has more screens; mobile backlog  
- **BLOCKED:** Role/platform forbidden
