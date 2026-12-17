# IRIS Lite — Project Manager Specification

**Role:** `project_manager` (display: Main Engineer / Project Manager)  
**Web workspace:** `project-manager`  
**Flutter persona:** `LitePersona.projectManager`  
**Finance:** Allowed in Flutter catalog, but Trade Bills / purchase modules filtered by live backend finance permissions

---

## Counts

| Metric | Count | Source |
|---|---:|---|
| Flutter Lite modules | **19** | `lite_modules.dart` (includes Operations) |
| Flutter primary tabs | **5** | overview, projects, dailyLogs, weeklyReports, settings |
| Canonical permissions (test catalog) | **102** | `canonical-permissions.ts` `project_manager` |

---

## Web module hierarchy

1. Dashboard  
2. Operations  
3. Projects (+ full cost workflow when cost roles allow)  
4. Sites (+ field operations APIs)  
5. Approvals  
6. Team  
7. Finance / Procurement / Workforce / Claims — **only if** advanced finance + plan modules + role helpers allow  
8. Audit — `audit.view` present for PM in catalog  

---

## Flutter Lite modules (actual)

Overview, Operations, Zones, Sites, Team, Drawings, Daily Logs, Weekly Reports, Trade Bills (gated), Learning, Calculators, Notifications, Settings, Purchase Management (+ weekly/monthly), Storage Management (+ weekly/monthly).

Finance gating: `LiteModuleCatalog.authorizedModules(..., financeAuthorized:)` removes financial modules when backend permissions are absent.

---

## Functional requirements

- Assigned projects/sites operations  
- Daily reports / photos / materials / attendance via site APIs  
- Decisions/approvals  
- Trade bills only when authorized  
- No org-owner-only plan management unless role permits  

---

## Reports

Weekly site reports + Lite reporting pack (14-day / monthly / enterprise screens exist in Flutter). Web export via `sites/{id}/reports/export`.

---

## Settings

Profile + project settings permissions (`project.settings.edit`) — do not expose Organisation Admin billing controls.
