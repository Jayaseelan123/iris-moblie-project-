# IRIS Lite — Screen Navigation Map

**Source:** `lite_navigator.dart`, `lite_modules.dart`, `lite_sidebar_drawer.dart`, `lite_role_shell.dart`  
**Rule:** Entry points below are Flutter Lite. Web entries listed for comparison only.

---

## Global navigation pattern

1. **AuthGate** → resolve `LitePersona` → **Lite role shell**.  
2. **Bottom nav** ≤ 5 primary tabs (`LiteModuleCatalog.primaryTabs`).  
3. **Drawer** (`LiteSidebarDrawer`) for remaining authorized modules.  
4. **LiteNavigator.open(context, persona, module)** pushes/replaces mapped screen.  
5. Unauthorized modules must not appear in nav, search, or deep links (`LiteModuleCatalog.allows`).

---

## Module → Flutter screen map

| LiteModule | Screen widget | File |
|---|---|---|
| overview | `LiteOverviewScreen` | `screens/lite_overview_screen.dart` |
| operations | `OperationsScreen` | `features/operations/operations_screen.dart` |
| projects / sites | Lite projects-sites **or** ERP projects/sites | `screens/lite_projects_sites_screen.dart` / ERP screens |
| team | `LiteTeamRolesScreen` (org admin) / restricted | `screens/lite_team_roles_screen.dart` |
| drawings | `LiteDrawingsScreen` | `screens/lite_drawings_screen.dart` |
| dailyLogs / dailySummary | `LiteDailyLogScreen` | `screens/lite_daily_log_screen.dart` |
| weeklyReports | `LiteWeeklyReportsScreen` | `screens/lite_weekly_reports_screen.dart` |
| tradeBills | `LiteTradeBillsScreen` | `screens/lite_trade_bills_screen.dart` |
| headcount | `LiteHeadcountScreen` | `screens/lite_headcount_screen.dart` |
| cementRegister | `LiteCementScreen` | `screens/lite_cement_screen.dart` |
| siteChecks | `CivilSiteChecksHubScreen` | `learning/civil_site_checks_screens.dart` |
| learning | `LiteLearningScreen` | `screens/lite_learning_screen.dart` |
| calculators | `LiteCalculatorsScreen` | `screens/lite_calculators_screen.dart` |
| notifications | `LiteNotificationsScreen` | `screens/lite_notifications_screen.dart` |
| settings | Org Admin → `LitePlanBillingScreen`; else `ProfileScreen` | plan_billing / profile |
| purchaseManagement | `LitePurchaseScreen` | `purchase_storage/lite_purchase_screens.dart` |
| storageManagement | `LiteStorageScreen` | `purchase_storage/lite_storage_screens.dart` |
| purchaseWeeklyReports | `LitePurchaseWeeklyReportScreen` | same |
| purchaseMonthlyReports | `LitePurchaseMonthlyReportScreen` | same |
| storageWeeklyReports | `LiteStorageWeeklyReportScreen` | same |
| storageMonthlyReports | `LiteStorageMonthlyReportScreen` | same |

Secondary navigations (push from modules): drawing viewer sheet, site photo verification, construction learning hub, weekly report wizard, trade bill evidence/approval queues, civil calculator detail screens, guided tour.

---

## Role primary tabs

| Persona | Tab 1 | Tab 2 | Tab 3 | Tab 4 | Tab 5 |
|---|---|---|---|---|---|
| Org Admin | Overview | Zones | Daily Logs | Weekly Reports | Settings |
| Design Team | Overview | Zones | Drawings | Learning | Settings |
| Project Manager | Overview | Zones | Daily Logs | Weekly Reports | Settings |
| Accounts Manager | Overview | Weekly Reports | Trade Bills | Notifications | Settings |
| Site Engineer | Overview | Site Checks | Daily Summary | Drawings | Settings |

---

## Canonical nested journeys (Flutter)

### Projects → Sites → Daily Ops
Overview/Zones → select Zone → Sites → select Site → Daily Logs / Headcount / Cement / Photos

### Drawings
Drawings → list → select → revision panel / viewer → (upload revision if allowed)

### Trade Bills (finance personas)
Trade Bills → filter → New / Photo&Sign / Approval Queue → detail → submit/decide/settle

### Reports
Weekly Reports → compile/wizard → detail → submit/acknowledge  
Purchase/Storage → Weekly/Monthly report screens

### Settings vs Profile
Org Admin Settings tab → Plan & Billing (+ profile/tour actions)  
Other personas Settings tab → ProfileScreen  

---

## Web comparison (entry points)

| Journey | Web |
|---|---|
| Home | `/dashboard` |
| Projects | `/projects` → `/projects/[id]` (+ workflow subnav) |
| Sites | `/sites` → `/sites/[siteId]` hub |
| Team | `/team` |
| Finance | `/finance/*` (gated) |
| Plan | `/plan`, `/billing` |
| SE web | `/mobile-only` |

---

## Drawer vs catalog (critical)

Drawer UI uses authorized `_catalog` **groups** (ISSUE-NAV-01 **fixed**). Role + RBAC filter which items appear. Group inventory:

1. **Workspace** — Overview, Operations, Notifications  
2. **Zones & Sites** — Zones, Sites, Team  
3. **Design & Drawings** — Drawings  
4. **Site Operations** — Daily Logs, Daily Summary, Site Checks, Headcount, Cement Register, Storage Management  
5. **Finance & Reports** — Weekly Reports, Trade Bills, Purchase Management, purchase/storage period reports  
6. **Tools & Resources** — Tools (Calculators), Learning  
7. **Account** — Settings  

**Discoverability rule for QA:** For each persona, every `modulesFor` entry must appear in at least one of: primary tabs, drawer catalog groups, or dashboard/More tile. Drawer now covers authorized catalog modules.

Extra PM gate: `authorizedModules(financeAuthorized: false)` strips all `isFinancial` modules even if in catalog.

---

## Dead-route / duplicate rules (QA checklist)

- [ ] Every drawer item calls `LiteNavigator.open` with a catalog-allowed module.  
- [x] Every catalog module is reachable from tabs, drawer, or dashboard (ISSUE-NAV-01 fixed).  
- [ ] Financial modules hidden when `!persona.canAccessFinance` (and PM RBAC finance strip).  
- [ ] Settings never opens Org Plan Billing for non–org-admin.  
- [ ] No second competing route for the same module without `replace` intent.  
- [ ] Back from detail returns to list, not auth splash.
