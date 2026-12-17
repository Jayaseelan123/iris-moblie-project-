# IRIS Lite — Organisation Admin Specification

**Roles:** `organization_owner`, `organization_admin`  
**Web workspace:** `admin` (`role-workspace.ts`)  
**Flutter persona:** `LitePersona.organizationAdmin`

---

## Counts (source-backed)

| Metric | Count | Source |
|---|---:|---|
| Flutter Lite modules (catalog) | **19** | `lite_modules.dart` `modulesFor(organizationAdmin)` (includes Operations) |
| Flutter primary bottom tabs | **5** | overview, projects, dailyLogs, weeklyReports, settings |
| Canonical permissions (test catalog) | **82** (`organization_admin`) | `canonical-permissions.ts` |
| Web top-nav links (max when gates open) | **11** | `Navbar.tsx` |
| Dedicated settings/plan pages (web) | `/plan`, `/billing`, `/settings/audit-logs` | page routes |

---

## Web module hierarchy (admin-capable)

1. **Dashboard** `/dashboard` — admin workspace  
2. **Operations** `/operations` — org operational rollup  
3. **Projects** `/projects` → project workflow (Overview, Takeoff, Specs, BOQ, Estimates, Budget, Variance)  
4. **Sites** `/sites` → `/sites/[siteId]` field hub  
5. **Finance** (if plan + advanced finance): invoices, bills, petty cash, payments, claims  
6. **Procurement** (if plan + advanced finance)  
7. **Workforce** (if plan + advanced finance)  
8. **Approvals** `/approvals`  
9. **Team** `/team`  
10. **Audit Logs** `/settings/audit-logs`  
11. **Plan / Billing** `/plan`, `/billing` (owner/admin)

---

## Flutter Lite module hierarchy (actual catalog)

1. Overview  
2. Operations  
3. Zones (projects)  
4. Sites  
5. Team  
6. Drawings  
7. Daily Logs  
8. Weekly Reports  
9. Trade Bills  
10. Learning  
11. Calculators  
12. Notifications  
13. Settings (plan/billing screen for org admin)  
14. Purchase Management  
15. Storage Management  
16. Purchase Weekly Reports  
17. Purchase Monthly Reports  
18. Storage Weekly Reports  
19. Storage Monthly Reports  

---

## Functional requirements

- Full org governance: members, projects, sites, settings view/edit (web permissions).  
- Plan visibility and payment restore for owners/admins.  
- Access to finance/procurement only when plan modules + org `advancedFinanceModules` allow (web).  
- Flutter must not enable AI; map `AI_DISABLED_ON_PLAN` / Lite AI-off rules.  
- Audit log access for admin roles on web; Flutter should not invent admin-only APIs.

---

## Settings (separate)

| Setting surface | Web | Flutter Lite today |
|---|---|---|
| Organisation / plan | `/plan`, `/billing` | `LitePlanBillingScreen` |
| Audit logs | `/settings/audit-logs` | Full ERP audit screen exists outside Lite shell |
| Profile | Account menu | Profile / settings tab |
| Team settings | `/team` | `LiteTeamRolesScreen` |

---

## Reports

- Web: site `reports/export`, operations rollup, finance reports via finance modules.  
- Flutter Lite: weekly + purchase/storage weekly/monthly + fourteen-day / monthly / enterprise report screens under `lib/features/lite/reporting/`.

---

## Related screens / APIs

- Org settings: `/api/v1/organizations/{id}/settings`  
- Operational rollup: `/api/v1/organizations/{id}/operational-rollup`  
- Auth/me membership + subscription lifecycle  
- Project/site CRUD + memberships  

---

## Gaps vs web (do not invent)

- Web cost workflow (takeoff→budget) is deeper than Flutter Lite Zones screen.  
- Web finance suite ≠ Flutter “Trade Bills” alone.  
- Learning/Calculators are Flutter-first, not HireIris web nav modules.
