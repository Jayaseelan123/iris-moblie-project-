# IRIS Lite — Flutter UI Implementation Plan

**Prerequisite:** Workflow audit docs complete (this package).  
**Visual reference:** Projects & Sites premium card layout (IRIS green, white surfaces, compact KPIs).  
**Constraint:** UI/UX + navigation presentation only — **no** API/schema/permission/business-logic changes.

---

## 1. Goals

1. Every role can discover every **catalog-authorized** module.  
2. Every screen fits a clear journey: enter → act → see result → go back.  
3. Shared design system (`iris_lite_ui.dart`) without cloning Zones layout onto every module.  
4. Honest handling of **BLOCKED** backend workflows (errors, empty states) — no mock success.

---

## 2. Non-goals (this phase)

- Implementing HireIris `/lite/*`, headcount, cement, weekly-reports, trade-bills backends.  
- Claiming `lite_500` / `AI_DISABLED_ON_PLAN` backend parity.  
- Enabling AI on Lite.  
- Exposing finance modules to Design Team or Site Engineer.

---

## 3. Design system usage

Reuse from `lib/features/lite/design_system/iris_lite_ui.dart`:

| Component | Use when |
|---|---|
| `IrisPageHeader` | Every module body top |
| `IrisPrimaryButton` / `IrisSecondaryButton` | Existing CTAs |
| `IrisModuleCard` | List/detail containers |
| `IrisStatRow` / `IrisStatCard` | **Existing** metrics only |
| `IrisSearchBar` / `IrisFilterChips` | Existing search/filters only |
| `IrisEmptyState` / `IrisStatusBadge` | Empty/status presentation |
| `IrisFormField` | Form labels without changing validators |

Layout adaptation:

| Module type | Layout |
|---|---|
| Zones/Sites | Project cards + KPI row (reference) |
| Drawings | Sheet cards + revision panel / viewer |
| Daily Logs | Date/activity + action sections |
| Headcount | Trade input rows in module card |
| Cement | Stock fields + closing summary |
| Trade Bills | Bill cards + status badges + filters |
| Reports | Period actions + report cards |
| Storage/Purchase | KPI + searchable lists |
| Learning/Calculators | Guide/calc menu cards |
| Settings | Grouped list tiles (plan vs profile) |

---

## 4. Navigation implementation checklist

Per role shell:

- [ ] Bottom tabs match `primaryTabs`.  
- [ ] Drawer groups match `LiteSidebarBuilder` permission filtering.  
- [ ] `LiteNavigator` covers all catalog modules.  
- [ ] Settings → Plan Billing **only** Org Admin; others → Profile.  
- [ ] Nested pushes (viewer, wizard, evidence) preserve back stack.  
- [ ] No dead buttons without handlers.

---

## 5. Module implementation order (UI only)

**Wave A — Core navigation polish (safe) + ISSUE-NAV-01**  
1. ~~Audit each persona: every `modulesFor` module must have a visible entry (tab, drawer, or dashboard tile).~~  
2. ~~Expand drawer to authorized `_catalog` groups (ISSUE-NAV-01 fixed; period reports added to catalog; tests updated).~~  
3. Polish Overview, Zones/Sites, Notifications, Settings/Profile, Learning, Calculators.

**Wave B — Documents / field UI**  
Drawings, Daily Logs (photo), Site Checks  

**Wave C — Finance presentation (mark API BLOCKED in QA)**  
Trade Bills, Purchase, Storage, period reports, Weekly Reports  

**Wave D — Persistence-sensitive field forms**  
Headcount, Cement — UI polish only; keep validators; expect API failures until backend exists  

---

## 6. Workflow presentation rules

For each screen after polish:

1. Header title + factual description.  
2. Primary action visible only if handler exists.  
3. After submit: snackbar/messenger + list refresh **if** API succeeds.  
4. On missing API: show failure message — never fake saved records.  
5. Superseded drawings keep exact warning copy.

---

## 7. Testing plan (post-UI)

| Test | Scope |
|---|---|
| `flutter analyze lib` | Must stay error-free |
| Existing Lite role/catalog tests | Must pass |
| Widget nav smoke per persona | Open every catalog module |
| Permission tests | Finance hidden for Design/SE |
| API integration | Mark MISSING routes BLOCKED |
| Android build | When CI/local available |
| iOS build | Where supported |

Live production CRUD: **authorized test org only**; no destructive prod writes.

---

## 8. Definition of Done (UI phase)

- [ ] All nine audit docs delivered.  
- [ ] Every persona can open every catalog module from nav.  
- [ ] Screens use Iris Lite design system consistently.  
- [ ] No new mock data or new endpoints.  
- [ ] BLOCKED workflows labeled in QA report.  
- [ ] Analyze clean for `lib/`.

---

## 9. Explicit deferrals (require product/backend approval)

1. HireIris routes for Lite overview/learning/headcount/cement/weekly-reports/trade-bills **or** approved remaps:
   - headcount → attendance/workers  
   - cement → materials/catalog  
   - daily-log → daily-reports  
   - trade-bills → supplier-bills / claims  
   - weekly-reports → reports/export + rollups  
2. Seeded `lite_500` plan (repo has none) vs actual plans (`base` closest lite-like) + AI disable contract.  
3. Silent client remaps without contract (forbidden in UI-only phase).  
4. Full web takeoff→budget cost workflow on mobile.  
5. Learning module on web (absent — Flutter-only content OK).

Evidence: [Explore HireIris web roles](e808f2d2-83fa-466e-aa20-945265032676).

**Until deferred items ship:** Flutter UI may look complete, but E2E readiness remains **PARTIAL/BLOCKED** per module tables in role workflow docs.
