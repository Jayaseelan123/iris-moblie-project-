# IRIS Lite — Accounts Manager Specification

**Role:** `finance_manager` (display: Finance/Admin)  
**Web workspace:** `finance`  
**Flutter persona:** `LitePersona.accountsManager`  
**Finance:** `canAccessFinance = true`

---

## Counts

| Metric | Count | Source |
|---|---:|---|
| Flutter Lite modules | **10** | `lite_modules.dart` |
| Flutter primary tabs | **5** | overview, weeklyReports, tradeBills, notifications, settings |
| Canonical permissions (test catalog) | **42** | `canonical-permissions.ts` `finance_manager` |
| Finance subnav items | **5** | `FinanceSubnav.tsx` |

---

## Web finance hierarchy

1. Dashboard (finance workspace)  
2. Client invoices `/finance/invoices`  
3. Supplier bills `/finance/bills`  
4. Petty cash `/finance/petty-cash`  
5. Payments `/finance/payments`  
6. Subcontractor claims `/finance/claims`  
7. Procurement (view PO/vendor) when plan allows  
8. Workforce / wages (finance wages permissions)  
9. Projects (view + cost summaries)  
10. Plan — **not** in Navbar Plan link (owner/admin only); finance may still see billing banners indirectly  

Gating: `advancedFinanceModules` org setting + plan `module_finance` / `module_procurement` / `module_subcontractor`.

---

## Flutter Lite modules (actual)

1. Overview  
2. Projects  
3. Sites  
4. Weekly Reports  
5. Trade Bills  
6. Purchase Management  
7. Purchase Weekly Reports  
8. Purchase Monthly Reports  
9. Notifications  
10. Settings  

**Not in Accounts catalog:** Learning, Calculators, Drawings, Daily Logs, Headcount, Cement, Storage.

---

## Functional requirements

- Load/create/review bills and payment-related records via existing finance APIs  
- Preserve amounts, tax, evidence, approval/rejection, audit history  
- Never leak finance data to Design/Site Engineer shells  
- Maker-checker / threshold rules remain backend-owned  

---

## Mapping note

Flutter “Trade Bills” is a Lite workflow surface; web equivalent families are **Supplier bills**, **Claims**, and related payment APIs — not a single identically named page.
