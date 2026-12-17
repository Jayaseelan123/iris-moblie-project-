# IRIS Lite — Organisation Admin Workflows

**Roles:** `organization_owner`, `organization_admin`  
**Web workspace:** `admin`  
**Flutter persona:** `LitePersona.organizationAdmin`  
**Catalog modules:** **19** (`LiteModuleCatalog.modulesFor`)  
**Primary tabs:** Overview, Zones, Daily Logs, Weekly Reports, Settings  

---

## Module: Overview / Dashboard

**Role:** Organisation Admin  
**Entry Point:** Web `/dashboard` · Flutter bottom tab Home / drawer Overview  
**Screen Flow:**
1. Dashboard / Overview loads.
2. Org KPIs / module tiles (Flutter) or admin workspace (web).
3. Tap tile → module screen.
4. Back to overview.

**Available Actions:** Open authorized modules; refresh live data.  
**API Integration:** Web dashboard session; Flutter `LiteApi.overview` → `/lite/overview` (**missing in HireIris** — treat overview as UI over `AppState` / other reads where available).  
**Permissions:** Full admin membership.  
**Final Expected Result:** Admin sees org control surface and can enter modules.  
**Status:** PARTIAL

---

## Module: Operations

**Role:** Organisation Admin  
**Entry Point:** Web `/operations` · Flutter drawer Operations  
**Screen Flow:** Operations rollup → site/project drill-down where UI provides links.  
**API Integration:** Org operational rollup endpoints (web). Flutter reuses `OperationsScreen`.  
**Status:** PARTIAL

---

## Module: Zones (Projects) & Sites

**Role:** Organisation Admin  
**Entry Point:** Web `/projects`, `/sites` · Flutter Zones / Sites  
**Screen Flow:**
1. Zones list (search/filter/stats).
2. Select zone → details / sites under zone.
3. Sites list → site context for daily ops.
4. Related: Team, Drawings, Daily Logs, Reports from site/zone context.

**Available Actions:** Create/select project & site where permissions allow; open related modules.  
**Required Fields:** Project/site name and association fields as enforced by existing create dialogs/APIs.  
**API Integration:** `/api/v1/projects`, `/api/v1/sites`, project sites.  
**Final Expected Result:** Admin can select a zone/site and continue into ops.  
**Status:** PARTIAL (Flutter lacks full web takeoff→budget chain)

---

## Module: Team & Roles

**Role:** Organisation Admin (invite gated)  
**Entry Point:** Web `/team` · Flutter Team  
**Screen Flow:**
1. Active members list.
2. Invitations list + status filters.
3. Invite form (email, Lite role, optional zone).
4. Send invitation → success/error → refresh lists.
5. Resend / revoke pending invites.

**Required Fields:** Work email; role from 5 Lite invite options.  
**Workflow Statuses:** PENDING, ACCEPTED, EXPIRED, REVOKED/CANCELLED (Flutter invitation UI).  
**API Integration:** Live invitation create/resend/revoke via `ApiService`.  
**Status:** PARTIAL vs full web team admin

---

## Module: Drawings (Drawing Vault)

**Role:** Organisation Admin (upload allowed for Org Admin / Design / PM personas in Flutter)  
**Entry Point:** Flutter Drawings · Web via project documents  
**Screen Flow:**
1. Zone selection.
2. Drawing list (search/status filters).
3. Select drawing → revision lifecycle panel.
4. Preview viewer.
5. Upload R0 / new revision → supersede prior → notify field (as UI copy).

**Workflow Statuses:** CURRENT / SUPERSEDED (and related lifecycle labels).  
**Warning preserved:** `SUPERSEDED — DO NOT USE FOR EXECUTION`  
**API Integration:** `/projects/{id}/documents`, versions, upload mutation.  
**Status:** PARTIAL

---

## Module: Daily Site Logs (Org Admin composite)

**Role:** Organisation Admin  
**Entry Point:** Flutter Daily Logs  
**Screen Flow:**
1. Select site.
2. View daily summary/activities.
3. Capture live-camera GPS photo (or guided verification).
4. Enter 14-trade headcount → Save.
5. Enter cement opening/received/used → closing computed → Save.

**Required Fields:** Non-negative integers for trades; cement quantities; closing ≥ 0.  
**API Integration:** Photos (existing site photos); headcount/cement Lite paths (**missing in HireIris**).  
**Status:** PARTIAL / BLOCKED for headcount & cement persistence parity

---

## Module: Weekly Reports

**Role:** Organisation Admin  
**Entry Point:** Flutter Weekly Reports  
**Screen Flow:** Zone select → list reports → compile/wizard → submit → acknowledge (role-gated).  
**API Integration:** `/projects/{id}/weekly-reports*` (**missing in HireIris**).  
**Status:** BLOCKED for backend parity

---

## Module: Trade Bills

**Role:** Organisation Admin (`canAccessFinance`)  
**Entry Point:** Flutter Trade Bills  
**Screen Flow:** Zone → summary KPIs → filters → create/evidence → submit → decide/settle.  
**API Integration:** `/projects/{id}/trade-bills*` (**missing**).  
**Status:** BLOCKED for backend parity

---

## Module: Purchase & Storage (+ period reports)

**Role:** Organisation Admin  
**Entry Point:** Flutter Purchase / Storage modules  
**Screen Flow:** List → filters/search → create/upload → detail → weekly/monthly reports.  
**Status:** PARTIAL (map to procurement/materials carefully; PO may be plan-disabled)

---

## Module: Learning & Calculators

**Role:** Organisation Admin  
**Entry Point:** Flutter only (no web Navbar pages)  
**Screen Flow:** Learning guides / Civil Site Checks hub; Calculators menu → on-device engines.  
**Status:** COMPLETE as Flutter-only (web N/A)

---

## Module: Notifications

**Role:** Organisation Admin  
**Entry Point:** Flutter Notifications  
**Screen Flow:** List → mark read / mark all read.  
**API Integration:** `/notifications`  
**Status:** PARTIAL

---

## Module: Settings / Plan & Billing / Profile

**Role:** Organisation Admin  
**Entry Point:** Settings tab → `LitePlanBillingScreen`; Profile via card/action  
**Screen Flow:** Plan usage → storage → features → billing portal → refresh entitlements; guided tour replay; profile.  
**Web counterparts:** `/plan`, `/billing`, audit logs.  
**Status:** PARTIAL (subscription constants vs seeded plans mismatch — see master audit)

---

## Org Admin readiness

| Module | Readiness |
|---|---|
| Overview | PARTIAL |
| Operations | PARTIAL |
| Zones/Sites | PARTIAL |
| Team | PARTIAL |
| Drawings | PARTIAL |
| Daily Logs | PARTIAL / BLOCKED (HC/Cement APIs) |
| Weekly Reports | BLOCKED |
| Trade Bills | BLOCKED |
| Purchase/Storage | PARTIAL |
| Learning/Calculators | COMPLETE (Flutter-only) |
| Notifications | PARTIAL |
| Settings/Plan | PARTIAL |
