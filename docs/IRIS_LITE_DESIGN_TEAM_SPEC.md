# IRIS Lite — Design Team Specification

**Role:** `architect_design_engineer`  
**Web workspace:** `project-manager` (shared workspace key; permissions differ)  
**Flutter persona:** `LitePersona.designTeam`  
**Finance:** `canAccessFinance = false` in Flutter; no Trade Bills in catalog

---

## Counts

| Metric | Count | Source |
|---|---:|---|
| Flutter Lite modules | **11** | `lite_modules.dart` |
| Flutter primary tabs | **5** | overview, projects, drawings, learning, settings |
| Canonical permissions (test catalog) | **25** | `canonical-permissions.ts` `architect_design_engineer` |

---

## Web-relevant surfaces

From permissions + project workflow visibility:

- Dashboard (project-manager workspace shell)  
- Projects → Overview, Takeoff, Specs, BOQ, Estimates (preparer roles include architect; Budget/Variance use `COST_ROLES` which **excludes** architect)  
- Documents / design upload & view (`design.*`, `document.*`)  
- Sites (limited — site view roles do **not** include architect in `SITE_VIEW_ROLES`; site access is project-scoped where granted)  
- Approvals / decisions (`decision.propose`, `decision.view`)  
- Team: **not** field-only, so Team nav can show  
- Finance / Procurement / Workforce: **not** in architect permission sets for invoices/payments; Navbar finance links require invoice/payment view roles  

---

## Flutter Lite modules (actual)

1. Overview  
2. Projects  
3. Sites  
4. Drawings  
5. Daily Logs (read-only where permitted)  
6. Learning  
7. Calculators  
8. Notifications  
9. Settings  
10. Storage Management  
11. Storage Weekly / Monthly Reports  

**Explicitly excluded:** Trade Bills, Purchase Management, Purchase reports.

---

## Financial restrictions (mandatory)

- No Trade Bills UI.  
- No organisation financial KPIs.  
- Scrub finance keys from overview payloads for non-finance personas (`lite_dashboard_base.dart`).  
- Backend remains authoritative (`FORBIDDEN_FINANCIAL_ACCESS` / missing permissions).

---

## Drawings requirements

Preserve web document revision model:

- List authorized drawings  
- Viewer (PDF/image)  
- Latest vs superseded  
- Warning text: `SUPERSEDED — DO NOT USE FOR EXECUTION`  
- APIs: `/api/v1/projects/{id}/documents` (+ versions)

---

## Settings

Profile/settings only — no org plan admin unless separately permitted (Plan link is owner/admin only on web).

---

## Gaps

- Web takeoff/BOQ/estimate depth exceeds Flutter Design dashboard shortcuts.  
- Flutter “Sites” for Design Team must respect assignment APIs; do not assume site membership.
