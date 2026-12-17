# IRIS Lite — Site Engineer Workflows

**Role:** `civil_site_engineer`  
**Web workspace:** `site-engineer` · Web login denied via `/mobile-only`  
**Flutter persona:** `LitePersona.siteEngineer` (`mobileOnly == true`)  
**Finance access:** **Denied**  
**Primary tabs:** Overview, Site Checks, Daily Summary, Drawings, Settings  

---

## Module: Overview

**Entry Point:** Home  
**Screen Flow:** Site engineer dashboard tiles → Daily Summary, Headcount, Cement, Drawings, Checks.  
**Status:** PARTIAL

---

## Module: Assigned Zones & Sites

**Entry Point:** Drawer Zones / Sites  
**Screen Flow:** View assigned projects/sites only → select active site for daily work.  
**Status:** PARTIAL

---

## Module: Daily Summary / Daily Logs

**Entry Point:** Daily Summary tab (`LiteDailyLogScreen`)  
**Screen Flow:**
1. Select site.
2. View daily summary.
3. Capture **live camera** photo with GPS (FAB) — gallery not authorized for proof path.
4. Offline queue when offline (non-web).

**API:** Site photos / daily-log paths as wired; verify live.  
**Status:** PARTIAL

---

## Module: Headcount (14 trades)

**Entry Point:** Drawer Headcount  
**Screen Flow:** Site select → enter 14 trade integer counts (no worker names) → Save → offline draft/sync.  
**API:** `/sites/{id}/daily-headcount` — **missing in HireIris**.  
**Status:** BLOCKED (backend) / UI PRESENT

---

## Module: Cement Register

**Entry Point:** Drawer Cement  
**Screen Flow:** Opening / Received / Used → Closing = Opening + Received − Used → Save (block negative closing).  
**API:** `/sites/{id}/cement-register` — **missing**.  
**Status:** BLOCKED (backend) / UI PRESENT

---

## Module: Site Checks (Civil Site Checks)

**Entry Point:** Site Checks tab  
**Screen Flow:** Hub → lesson → checklist/quiz educational content.  
**Note:** Educational only — does not approve real site work.  
**Status:** COMPLETE (Flutter content module)

---

## Module: Drawings (viewer)

**Entry Point:** Drawings tab  
**Screen Flow:** Assigned drawings → open viewer → revision history (upload typically not SE).  
**Superseded warning preserved.**  
**Status:** PARTIAL

---

## Module: Weekly Reports (view/contribute as permitted)

**Entry Point:** Drawer Weekly Reports  
**Screen Flow:** View reports for assigned projects; edit gates exclude SE in Flutter `_canEdit`.  
**API missing** for weekly-reports.  
**Status:** BLOCKED / PARTIAL

---

## Module: Learning, Calculators, Storage, Notifications, Settings

**Entry Point:** Drawer / Settings → Profile  
**Finance modules:** NOT APPLICABLE  
**Status:** Learning/Calculators COMPLETE; others PARTIAL

---

## Site Engineer readiness

| Module | Readiness |
|---|---|
| Mobile-only web gate | COMPLETE (product rule) |
| Daily photo capture UI | PARTIAL |
| Headcount UI | PARTIAL · API BLOCKED |
| Cement UI | PARTIAL · API BLOCKED |
| Drawings viewer | PARTIAL |
| Site Checks learning | COMPLETE |
| Trade Bills / Purchase | NOT APPLICABLE |
