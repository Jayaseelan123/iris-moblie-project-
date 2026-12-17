# IRIS Lite — Mobile UI/UX Plan

**Product:** IRIS Lite Flutter (`fudho_app`)  
**Principle:** Preserve HireIris business meaning; redesign for mobile. Do not shrink the web navbar.

---

## 1. Design system (existing tokens)

Reuse:

- `AppColors`, `AppTokens`  
- `LiteScaffold`, `LiteStateView`, KPI chips, module grids  
- `IrisMessenger` / `IrisMessages` for consistent feedback  

Avoid: purple AI-template looks, oversized cards, dense desktop tables without mobile adaptation.

---

## 2. Five separate shells

| Persona | Shell entry | Primary tabs (max 5) | Drawer |
|---|---|---|---|
| Organisation Admin | `LiteOrgAdminDashboard` | Home, Zones, Daily Log, Reports, Profile | Full authorized catalog |
| Design Team | `LiteDesignDashboard` | Home, Zones, Drawings, Learning, Profile | No finance |
| Project Manager | `LiteProjectManagerDashboard` | Home, Zones, Daily Log, Reports, Profile | Finance if authorized |
| Accounts Manager | `LiteAccountsDashboard` | Home, Reports, Trade Bills, Notifications, Profile | Purchase reports |
| Site Engineer | `LiteSiteEngineerDashboard` | Home, Checks, Daily Log, Drawings, Profile | Field ops; no finance |

Implementation: `LiteRoleShell` + `LiteModuleCatalog` + `LiteSidebarDrawer`.

---

## 3. Navigation rules

1. Bottom nav ≤ 5 destinations.  
2. Remaining modules via home grid + drawer.  
3. Direct navigation blocked by `LiteNavigator` permission checks.  
4. Settings/Profile separated: Org Admin settings → plan/billing; others → profile.  
5. Site Engineer: block Flutter web shell; require native app.

---

## 4. Screen patterns

| Pattern | Use |
|---|---|
| List → detail | Projects, sites, drawings, bills |
| Wizard | Weekly report, trade bill workflow |
| Form with validation | Cement, headcount, daily log |
| Camera + metadata | Live site photos |
| Horizontal scroll / cards | Wide report tables |
| Empty / loading / error | `IrisMessages` + `LiteStateView` |

---

## 5. Content parity rules

- Keep field labels and status enums aligned with web where APIs share them.  
- Do not drop superseded drawing warning.  
- Do not invent Learning/Calculator as “web modules”; present as Lite tools.  
- Prefer cards over 10-column tables; ensure all authorized fields reachable.

---

## 6. Implementation phases (after docs)

### Already present in Flutter (baseline)

Five personas, catalogs, dashboards, drawings, daily logs, headcount, cement, photos, trade bills, purchase/storage, learning, calculators, guided tour, messaging, SE web block, plan billing screen, reporting pack files.

### Priority gaps (web-deeper / incomplete)

1. Project cost workflow (takeoff → budget) mobile subset for Design/PM — **only if Lite-eligible** and APIs usable without AI.  
2. Accounts: clearer mapping UI from Trade Bills → supplier bills / claims / payments.  
3. Org Admin: operations rollup screen parity with `/operations`.  
4. Settings split: notification/security vs profile where APIs exist.  
5. Confirm production plan row for `lite_500` with Super Admin (backend seed missing).  
6. Broader `IrisMessenger` adoption across remaining snackbars.  
7. Screenshot evidence pack per role for QA.

### Explicit non-goals (this Lite pass)

- Do not port Platform Super Admin console.  
- Do not enable AI.  
- Do not unlock enterprise modules disabled by plan flags.  
- Do not give Site Engineer web access.

---

## 7. QA checklist (per role)

- Login → correct shell  
- Module count matches catalog after permission filter  
- Unauthorized module snackbar / block  
- Finance privacy  
- SE web denial  
- Analyze + role tests green  
- Android build; iOS when toolchain available  

Do not mark PASS without evidence.
