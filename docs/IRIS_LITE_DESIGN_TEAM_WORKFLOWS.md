# IRIS Lite — Design Team Workflows

**Role:** `architect_design_engineer`  
**Web workspace bucket:** `project-manager` (shared with `project_manager` via `resolveDashboardWorkspace` — not a separate web shell)  
**Flutter persona:** `LitePersona.designTeam`  
**Finance access:** **Denied** (`canAccessFinance == false`)  
**Catalog modules:** Overview, Zones, Sites, Drawings, Daily Logs (read-only), Learning, Calculators, Notifications, Settings, Storage (+ storage reports)

**Web note:** Design Team uses the same project-manager workspace chrome as PM; permission sets differ (`canonical-permissions.ts`). Lite Flutter keeps a dedicated persona catalog that strips financial modules.  

---

## Module: Overview

**Entry Point:** Flutter Home tab  
**Screen Flow:** Design-focused overview tiles → open Drawings / Zones / Learning.  
**Permissions:** No Trade Bills / Purchase financial modules.  
**Status:** PARTIAL

---

## Module: Zones & Sites

**Entry Point:** Bottom tab Zones / drawer Sites  
**Screen Flow:** Browse assigned zones/sites → open details → navigate to drawings/daily read-only context.  
**Restrictions:** No inventing org-admin create rights if membership lacks them.  
**Status:** PARTIAL

---

## Module: Drawings (primary)

**Entry Point:** Bottom tab Drawings  
**Screen Flow:**
1. Drawing list (search/category/status).
2. Open viewer / revisions.
3. Upload / revision when persona upload gate allows (Flutter includes Design Team in `_canUpload` for drawings).

**Warning:** `SUPERSEDED — DO NOT USE FOR EXECUTION`  
**API:** Project documents + versions (present).  
**Status:** PARTIAL

---

## Module: Daily Logs (read-only)

**Entry Point:** Drawer Daily Logs  
**Screen Flow:** Select site → view summary/activities.  
**Permissions:** Flutter marks Design Team `_readOnly` — no live photo FAB.  
**Status:** PARTIAL

---

## Module: Storage (non-financial file storage)

**Entry Point:** Drawer Storage  
**Screen Flow:** Digital files / inventory tabs as implemented — **no** purchase/trade bill modules.  
**Status:** PARTIAL

---

## Module: Learning & Calculators

**Entry Point:** Bottom Learning / drawer Calculators  
**Screen Flow:** Guides / Civil Site Checks; on-device calculators.  
**Status:** COMPLETE (Flutter-only; web N/A)

---

## Module: Notifications & Settings

**Entry Point:** Drawer / Settings tab → Profile (non–org-admin settings path)  
**Status:** PARTIAL

---

## Explicitly restricted

- Trade Bills, Purchase Management, Purchase reports  
- Org Plan/Billing admin surfaces  
- AI Ask IRIS (`showAi => false`)

## Design Team readiness

| Module | Readiness |
|---|---|
| Drawings | PARTIAL |
| Zones/Sites | PARTIAL |
| Daily Logs (RO) | PARTIAL |
| Learning/Calculators | COMPLETE |
| Storage | PARTIAL |
| Finance modules | NOT APPLICABLE |
