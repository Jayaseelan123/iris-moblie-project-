# IRIS Lite — Site Engineer Specification

**Role:** `civil_site_engineer`  
**Web workspace:** `site-engineer`  
**Flutter persona:** `LitePersona.siteEngineer`  
**Platform:** **Mobile only** (`mobileOnly = true`, `webAccessBlocked`)  
**Finance:** Blocked (`canAccessFinance = false`, no Trade Bills)

---

## Counts

| Metric | Count | Source |
|---|---:|---|
| Flutter Lite modules | **16** | `lite_modules.dart` |
| Flutter primary tabs | **5** | overview, siteChecks, dailySummary, drawings, settings |
| Headcount trades | **14** | `LiteHeadcountTrades` |
| Canonical permissions (test catalog) | **42** | `canonical-permissions.ts` |
| Web field-only roles (Team hidden) | includes SE | `isFieldOnlyUiRole` |

---

## Platform restriction

1. Authenticate (Supabase / existing auth).  
2. Resolve role.  
3. If `civil_site_engineer` and client is not `X-IRIS-Client: mobile` → `403 WEB_ACCESS_BLOCKED`.  
4. Do not load dashboard or expose org/project data on web.  
5. Message: *Site Engineer access is available only through the IRIS mobile application...*  

Evidence: `platform-access.ts`, auth login/me, authorization-engine, Flutter AuthGate + `LiteRoleHome(isWebOverride)`.

---

## Web-accessible capabilities (when mobile client allowed)

Navbar for field roles (non-subcontractor): Dashboard, Operations, Projects, Sites, Approvals — **no Team**, finance links only if role helpers allow (SE is not in client invoice/payment view sets).

Site hub APIs: today, daily-reports, attendance, photos, materials, stock.count, inspections, issues, RFIs, decisions evidence, progress, reports/export.

Permissions highlight: `site.*`, `design.view`, `document.view/download`, `site.photo.*`, `site.daily_report.*`, `site.stock.count`, `workers.view` — **no** client invoice create/payment create.

---

## Flutter Lite modules (actual)

1. Overview (My Dashboard)  
2. Projects  
3. Sites  
4. Site Checks  
5. Headcount (14 trades, aggregate counts)  
6. Cement Register (closing = opening + received − used; no negative)  
7. Daily Summary / Daily Logs  
8. Drawings (+ superseded warning)  
9. Weekly Reports  
10. Learning (+ Civil Site Checks learning contents)  
11. Calculators  
12. Notifications  
13. Settings / Profile  
14. Storage Management  
15. Storage Weekly Reports  
16. Storage Monthly Reports  

Dashboard actions also: Live Site Photos (GPS + SHA-256 verification screen).

---

## Financial privacy

Never expose: Trade Bills, contractor payment amounts, org financial reports, salary, payment approvals, unauthorized purchase amounts, finance KPIs.

Enforce in Flutter catalog **and** backend permissions.

---

## Settings

Profile only — no Organisation Admin plan/billing controls.
