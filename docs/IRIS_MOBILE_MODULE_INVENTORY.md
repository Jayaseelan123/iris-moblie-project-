# IRIS Mobile — Phase 1 Module Inventory

**Source of truth:** navigation code in `fudho_app` (not assumptions).  
**Date:** 2026-12-12

## Navigation systems

| Product | Entry | Module count |
|---------|-------|--------------|
| ERP (non-Lite roles) | `MainAppDrawer` + `MainNavigationShell` + `ModulesScreen` | **11** |
| IRIS Lite (5 personas) | `LiteModule` enum + persona catalogs + sidebar | **21** enum modules |

Role switch: `app_router.dart` `_RoleAwareHome` → Lite shell or ERP shell.

---

## A. ERP sidebar modules (11)

| # | Module | Existing Screen | Subscreens | Backend | Current Status |
|---|--------|-----------------|------------|---------|----------------|
| 1 | Dashboard | `DashboardScreen` | Risk alerts, role bodies | `AppState.fetchLiveData` | PARTIALLY WORKING |
| 2 | Operations | `OperationsScreen` | In-screen activity lists | AppState activities | PARTIALLY WORKING |
| 3 | Zone (Projects) | `ProjectsScreen` | `ProjectDetailsScreen`, docs | Projects + documents APIs | PARTIALLY WORKING |
| 4 | Sites | `SitesScreen` | `SiteUpdateScreen`, daily report | Site ops APIs | PARTIALLY WORKING |
| 5 | Finance | `FinanceScreen` | Ledger / invoice UI | Finance APIs | PARTIALLY WORKING |
| 6 | Procurement | `ProcurementScreen` | PO/vendor flows | PO APIs; MODULE_DISABLED aware | PARTIALLY WORKING |
| 7 | Workforce | `WorkforceScreen` | Worker sheets | Worker APIs | PARTIALLY WORKING |
| 8 | Claims | `ClaimsScreen` | List/detail | AppState claims | PARTIALLY WORKING |
| 9 | Approvals | `ApprovalsScreen` | Pending aggregate | Read-only; decisions web | PARTIALLY WORKING |
| 10 | Team | `UsersScreen` | Invite sheets | Invitation APIs | PARTIALLY WORKING |
| 11 | Audit Logs | `AuditLogsScreen` | History list | Audit APIs | PARTIALLY WORKING |

**Orphan screens (not in 11-module drawer):** Materials, Tasks, Reports, Overview, Ask IRIS, Profile.

---

## B. IRIS Lite modules (21 enum)

| Module | Existing Screen | Subscreens | Backend | Current Status |
|--------|-----------------|------------|---------|----------------|
| overview | Persona dashboards / `LiteOverviewScreen` | Manual check | `/lite/overview` | PARTIALLY WORKING |
| projects | `LiteProjectsSitesScreen` / `ProjectsScreen` | Zone details | Projects APIs | PARTIALLY WORKING |
| sites | Same / `SitesScreen` | Site console | Sites APIs | PARTIALLY WORKING |
| team | `LiteTeamRolesScreen` / `UsersScreen` | Invite flows | Invitations | PARTIALLY WORKING |
| drawings | `LiteDrawingsScreen` | Viewer, revisions | Documents APIs | PARTIALLY WORKING |
| dailyLogs | `LiteDailyLogScreen` | Photo, embedded ops | daily-log + photos | PARTIALLY WORKING |
| dailySummary | `LiteDailyLogScreen` | Same | Same | PARTIALLY WORKING |
| headcount | `LiteHeadcountScreen` | — | daily-headcount | PARTIALLY WORKING |
| cementRegister | `LiteCementScreen` | — | cement-register | PARTIALLY WORKING |
| weeklyReports | `LiteWeeklyReportsScreen` | Wizard, report hubs | weekly-reports | PARTIALLY WORKING |
| tradeBills | `LiteTradeBillsScreen` | Evidence, approvals | trade-bills | PARTIALLY WORKING |
| learning | `LiteLearningScreen` | Hub, checklist | `/lite/learning` | PARTIALLY WORKING |
| calculators | `LiteCalculatorsScreen` | 6 tools | `/lite/calculators/compute` | WORKING — YES (catalog) |
| notifications | `LiteNotificationsScreen` | — | `/notifications` | PARTIALLY WORKING |
| settings | Plan billing / Profile | Legal links | Profile / plan | PARTIALLY WORKING |
| purchaseManagement | `LitePurchaseScreen` | Detail | Purchase service | PARTIALLY WORKING |
| purchaseWeeklyReports | `LitePurchaseWeeklyReportScreen` | — | Purchase service | PARTIALLY WORKING |
| purchaseMonthlyReports | `LitePurchaseMonthlyReportScreen` | — | Purchase service | PARTIALLY WORKING |
| storageManagement | `LiteStorageScreen` | Files/inventory | Storage service | PARTIALLY WORKING |
| storageWeeklyReports | `LiteStorageWeeklyReportScreen` | — | Storage service | PARTIALLY WORKING |
| storageMonthlyReports | `LiteStorageMonthlyReportScreen` | — | Storage service | PARTIALLY WORKING |

**Extra catalog (not enum):** 14-day / monthly / enterprise reports, compliance, Ask IRIS (BLOCKED on Lite).

---

## C. Critical gaps to close in implementation

1. ERP `ModulesScreen` lists all 11 without RBAC filters (drawer correctly filters).
2. Approvals: no mobile approve/reject — must show clear web-only decision state, not fake actions.
3. Lite overview module grid may not apply PM finance authorization filter.
4. `showModuleAiSheet` defined but unwired; Lite must keep AI disabled (`lite_500`).
5. Premium mobile nav consistency across ERP drawer + Lite sidebar.
6. Guided multi-step create flows where forms are dense.
7. Module verification statuses must reflect actual tests, not optimistic defaults.
