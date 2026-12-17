# IRIS Lite — Project Manager (Zone Manager) Workflows

**Role:** `project_manager`  
**Web workspace:** `project-manager`  
**Flutter persona:** `LitePersona.projectManager` (UI title: Zone Manager)  
**Finance access:** Allowed in persona catalog; Flutter still checks RBAC finance permissions for Trade Bills load.  
**Primary tabs:** Overview, Zones, Daily Logs, Weekly Reports, Settings  

---

## Module: Overview & Operations

**Entry Point:** Home / Operations drawer  
**Screen Flow:** PM overview → open zones, daily logs, reports, drawings.  
**Do not assume** all Org Admin modules (e.g. full plan billing admin) are available.  
**Status:** PARTIAL

---

## Module: Zones, Sites, Team

**Entry Point:** Zones tab / Sites / Team drawer  
**Screen Flow:**
1. Manage assigned zones/sites.
2. Open site for daily ops.
3. Team visibility where membership permissions allow (not full org-owner governance).

**Web counterpart:** Projects + Sites + Team (non-field).  
**Status:** PARTIAL

---

## Module: Drawings

**Entry Point:** Drawer Drawings  
**Screen Flow:** List → viewer → revisions; upload when Flutter upload gate includes PM.  
**API:** Documents + versions.  
**Status:** PARTIAL

---

## Module: Daily Logs

**Entry Point:** Daily Logs tab  
**Screen Flow:** Site select → summary → photos/headcount/cement depending on screen variant.  
**API gaps:** Headcount/cement Lite routes missing in HireIris.  
**Status:** PARTIAL / BLOCKED (persistence)

---

## Module: Weekly Reports

**Entry Point:** Reports tab  
**Screen Flow:** Compile/wizard → draft → submit → (accounts/org acknowledge).  
**API:** weekly-reports (**missing**).  
**Status:** BLOCKED

---

## Module: Trade Bills / Purchase / Storage

**Entry Point:** Drawer financial & materials modules  
**Screen Flow:** Create/submit trade bills if finance authorized; purchase/storage management + period reports.  
**API gaps:** trade-bills missing; purchase maps partially to existing APIs.  
**Status:** PARTIAL / BLOCKED

---

## Module: Learning, Calculators, Notifications, Settings

**Entry Point:** Drawer / Settings → Profile  
**Status:** Learning/Calculators COMPLETE (Flutter-only); others PARTIAL

---

## PM readiness

| Module | Readiness |
|---|---|
| Zones/Sites/Team | PARTIAL |
| Drawings | PARTIAL |
| Daily Logs | PARTIAL / BLOCKED |
| Weekly Reports | BLOCKED |
| Trade Bills | BLOCKED |
| Purchase/Storage | PARTIAL |
| Learning/Calculators | COMPLETE |
| Org Plan Billing | NOT APPLICABLE (org admin) |
