# IRIS Lite — Web vs Mobile Parity & Quality Snapshot

**Date:** 2026-12-15  
**Scope:** Evidence after Phase 1–5 documentation. Full module-by-module screenshot QA is still outstanding.

---

## Parity table (catalog-level)

| Role | Web primary surfaces (gated) | Flutter Lite modules (catalog) | Content match | Functionality match | Status |
|---|---:|---:|---|---|---|
| Organisation Admin | ~11 nav + project/site/finance trees | 18 | PARTIAL | PARTIAL | WORKING baseline |
| Design Team | Projects/design/docs (+ shared PM workspace) | 11 | PARTIAL | PARTIAL | WORKING baseline |
| Project Manager | Ops + projects + sites + gated finance | 18 | PARTIAL | PARTIAL | WORKING baseline |
| Accounts Manager | Finance subnav (5) + procurement/wages | 10 | PARTIAL | PARTIAL | WORKING baseline |
| Site Engineer | Field nav; **web blocked** | 16 | PARTIAL (mobile) | PARTIAL | WORKING + web BLOCKED |

Counts are **actual catalog/nav counts**, not estimates. “PARTIAL” means mobile covers core Lite workflows but does not yet duplicate every HireIris nested page (especially takeoff→budget and full finance suite).

---

## Completed (evidence)

- Five separate Lite personas and catalogs  
- Role dashboards + shell/drawer/navigator  
- Site Engineer mobile-only + backend `WEB_ACCESS_BLOCKED`  
- Iris messaging layer  
- Headcount 14 trades, cement closing formula, drawings/learning/calculators, trade bills, purchase/storage screens  
- Docs set under `docs/iris_lite_master/`  

Tests previously green for role catalog, messaging, five-role dashboards (11 tests). Re-run before release.

---

## Incomplete / blockers

| Item | Severity | Notes |
|---|---|---|
| Seeded `lite_500` plan missing in HireIris SQL | High (product) | Flutter constant only; registration ₹500 ≠ subscription |
| Full web cost workflow on mobile | Medium | Takeoff/BOQ/estimate/budget pages not Lite-ported |
| Full finance suite on mobile | Medium | Lite Trade Bills ≠ all `/finance/*` pages |
| Operations page parity | Medium | Web `/operations` richer than dashboard KPIs |
| Screenshot evidence per role/module | Medium | Required before claiming PASS |
| iOS build status | Unknown | Environment-dependent |
| Vitest platform-access in CI | Low | Needs local vitest install / alias |

---

## Analyze / builds

| Check | Last known |
|---|---|
| `flutter analyze` (Lite messaging + role files) | Clean |
| Role/messaging widget tests | 11/11 passed (prior session) |
| Android build | Not re-run in this documentation pass |
| iOS build | Not re-run |

---

## Next implementation order

1. Confirm/create production `lite_500` plan row (Super Admin / approved backend change).  
2. Org Admin operations rollup mobile screen (existing API).  
3. Accounts clearer bills/payments navigation mapping.  
4. Design/PM document-centric deep links without enabling AI takeoff regeneration if plan disables AI.  
5. Expand IrisMessenger coverage + screenshot QA pack.
