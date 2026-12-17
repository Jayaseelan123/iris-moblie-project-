# IRIS Lite — Accounts Manager Workflows

**Role:** `finance_manager`  
**Web workspace:** `finance`  
**Flutter persona:** `LitePersona.accountsManager`  
**Primary tabs:** Overview, Weekly Reports, Trade Bills, Notifications, Settings  
**Catalog focus:** Finance — Zones/Sites context, weekly reports, trade bills, purchase (+ reports). No Learning/Calculators/Drawings/Daily Logs in Lite catalog.

**Web nav note (HireIris):** Finance workspace primary links include Finance, Projects, Team, Sites, Reports — **Approvals is not in the finance Navbar set** per `Navbar.tsx` role helpers. Lite Accounts catalog similarly has no Approvals module; bill decide/settle lives under Trade Bills UI. Web bill surface is `/finance/bills` → org `supplier-bills` (not Flutter `/trade-bills`).

---

## Module: Overview

**Entry Point:** Home  
**Screen Flow:** Accounts-focused overview → Trade Bills / Reports / Purchase.  
**Web counterpart:** Finance dashboard workspace.  
**Status:** PARTIAL

---

## Module: Zones & Sites (context)

**Entry Point:** Drawer  
**Screen Flow:** Select zone/site context for bills and reports — not field capture workflows.  
**Status:** PARTIAL

---

## Module: Trade Bills (primary)

**Entry Point:** Bottom tab Trade Bills  
**Screen Flow:**
1. Bill list + filters.
2. Create / photo-sign / approval queue (as implemented).
3. Bill details + evidence.
4. Submit.
5. Review / approve / reject / settle with UTR where UI provides handlers.

**Permissions:** Decide actions for accounts/org admin personas.  
**API Integration:** `/projects/{id}/trade-bills*` — **not present** in HireIris source.  
**Web note:** Web finance uses `/finance/bills` (supplier bills) under advanced finance — **different surface** from Lite trade-bill wizard.  
**Status:** BLOCKED (backend parity) / PARTIAL (UI shell)

---

## Module: Purchase (+ weekly/monthly reports)

**Entry Point:** Drawer Purchase Management / report modules  
**Screen Flow:** Purchase records → filters → create → settlement → period reports.  
**Status:** PARTIAL

---

## Module: Weekly Reports

**Entry Point:** Reports tab  
**Screen Flow:** Review submitted weekly reports → acknowledge where `_canAcknowledge` includes accounts.  
**API:** weekly-reports (**missing**).  
**Status:** BLOCKED

---

## Module: Notifications & Settings

**Entry Point:** Notifications tab / Settings → Profile  
**Status:** PARTIAL

---

## Explicitly restricted in Lite catalog

- Drawings vault as primary design workflow  
- Headcount / Cement / Site Checks  
- Learning / Calculators  
- Org Plan Billing admin  

## Accounts readiness

| Module | Readiness |
|---|---|
| Trade Bills UI | PARTIAL |
| Trade Bills E2E API | BLOCKED |
| Purchase | PARTIAL |
| Weekly Reports | BLOCKED |
| Web Finance invoices/claims depth | NOT APPLICABLE to Lite catalog (exists on web when gated) |
