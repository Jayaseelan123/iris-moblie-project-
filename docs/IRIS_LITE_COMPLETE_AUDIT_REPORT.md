# IRIS Lite — Complete AI Review & Functional Audit Report

**Audit date:** 2026-12-15  
**Scope:** Flutter app `fudho_app` (IRIS Lite) vs HireIris-AI backend  
**Rule followed:** AUDIT ONLY — **no application code was modified** during this audit.  
**Legend:** **VERIFIED** = executed or source-proven · **UNTESTED** = not executed in this pass · **CODE** = static evidence only

---

## Executive summary

IRIS Lite has a solid five-role mobile shell, finance/AI client gates, Site Engineer web block, and on-device calculators. The audit found **critical product/backend mismatches**: Flutter calls `/api/v1/lite/*` routes that **do not exist** in HireIris source; Flutter displays a `lite_500` / unlimited / `AI_DISABLED_ON_PLAN` model that the seeded backend does **not** implement (backend uses plan rows + `AI_CREDITS_EXHAUSTED` 402 instead). Full-repo `flutter analyze` fails heavily on **stale tests** renaming Zone↔Project; `lib/` has **0 analyzer errors** (warnings only). Live five-role E2E against production was **not** run.

**Recommendation:** Do not claim full Lite subscription or `/lite/*` API parity until backend plan + routes (or Flutter remapping) are approved. Prioritize fixing missing Lite API surface and subscription truthfulness before further UI work.

---

## Category scorecard

| Category | Status | Findings (summary) |
|---|---|---|
| UI/UX | **PASS with gaps** | Five distinct shells, consistent tokens; messaging partially centralized; some ERP screens reused |
| AI Review | **FAIL** | Client AI off is VERIFIED; claimed `403 AI_DISABLED_ON_PLAN` **not found** in HireIris; real code is `AI_CREDITS_EXHAUSTED` (402) |
| API Integration | **FAIL** | `LiteApi` targets `/lite/overview`, `/lite/learning`, `/lite/calculators/compute` — **0** such routes in HireIris |
| Database | **UNTESTED** (PASS expected via backend) | Flutter uses JWT + Next API only; no direct DB; RLS not re-probed live |
| Authentication | **PASS (CODE)** | Supabase Auth + Bearer; `service_role` guards present; SE web block wired |
| Role Permissions | **PASS with issues** | Catalog/tests VERIFIED for finance/SE; sidebar permission test **broken** (stale Zone* names) |
| Lite Subscription | **FAIL** | Flutter marketing `lite_500` / unlimited ≠ seeded HireIris plans; registration ₹500 ≠ subscription |
| Security | **PASS with issues** | No service_role in app (CODE); finance scrubbing CODE; Super Admin mapped into Org Admin Lite shell |
| Module Functionality | **PARTIAL** | Many screens exist; CRUD/live backend **UNTESTED** for most modules this pass |
| Flutter Quality | **FAIL (repo) / PASS (lib)** | Full analyze **627** issues (mostly tests); `lib` **0 errors / 22 warnings**; targeted Lite tests mostly green |

---

## Evidence executed this pass

| Check | Result |
|---|---|
| `flutter analyze` (whole project) | **FAIL** — 627 issues (dominated by obsolete `Zone*` test/API names) |
| `flutter analyze lib` | **0 errors**, 22 warnings, infos |
| Lite/security tests batch | **28 passed**, **1 failed to load** (`lite_sidebar_permission_test.dart` — `ZoneView` / `ZoneManager`) |
| HireIris `/api/v1/lite/**` glob | **0 files** |
| HireIris `AI_DISABLED_ON_PLAN` grep | **0 matches** |
| HireIris plan seed `lite_500` | **Absent** (`free_trial`/`base`/`standard`/`premium`/`enterprise`) |
| Android debug build | **INCOMPLETE** — still running / no success log captured before audit close |
| iOS build | **UNTESTED** |
| Live login / CRUD against production | **UNTESTED** |
| Live RLS / org isolation probes | **UNTESTED** |

---

## 1. UI/UX

**Status: PASS with gaps**

### Verified (CODE)
- Five personas + separate dashboards under `lib/features/lite/dashboards/`.
- Bottom nav ≤5 + drawer (`lite_role_shell.dart`, `lite_sidebar_drawer.dart`).
- `IrisMessages` / `IrisMessenger` for central copy.
- Superseded drawing banner string present (`lite_widgets.dart`).
- SE web gate UI (`LiteRoleHome`, AuthGate).

### Issues

#### ISSUE-UI-01 — Incomplete IrisMessenger migration
- **Module/screen:** App-wide snackbars  
- **Path:** Many screens still use raw `ScaffoldMessenger` (e.g. plan billing guided-tour fallback)  
- **Severity:** Low  
- **Expected:** Consistent Iris messaging  
- **Actual:** Mixed patterns  
- **Root cause:** Incremental rollout  
- **Fix:** Migrate remaining snackbars after approval  

#### ISSUE-UI-02 — Settings not fully split
- **Module:** Settings  
- **Path:** Org Admin → `lite_plan_billing_screen.dart`; others → `profile_screen.dart`  
- **Severity:** Medium (product)  
- **Expected:** Separate org/account/notification/security settings where web defines them  
- **Actual:** Collapsed into plan billing or profile  
- **Root cause:** Lite scope  
- **Fix:** Split only where APIs exist  

---

## 2. AI Review and Intelligence Audit

**Status: FAIL** (backend contract mismatch; client Lite block OK)

### Verified (CODE + tests)
- `LitePersona.showAi => false` for all five personas (`lite_persona.dart:37`).
- `AskIrisScreen` blocks Lite users before query (`ask_iris_screen.dart:81-97`) and shows Lite plan + claimed `403 AI_DISABLED_ON_PLAN` text.
- `ModuleAiSheet` / `lite_module_assistant.dart` refuse AI when Lite.
- `AppFailure` maps `AI_DISABLED_ON_PLAN` (`app_failure.dart`).
- Civil calculators are **on-device** (`CivilCalculatorEngine`) — not AI.
- Manual check path independent of AI.

### Issues

#### ISSUE-AI-01 — `AI_DISABLED_ON_PLAN` not implemented in HireIris [Critical]
- **Module:** Ask IRIS / AI API  
- **Path (Flutter):** `ask_iris_screen.dart:92`, `app_failure.dart:40-46`, overview catalog  
- **Path (Backend):** No matches for `AI_DISABLED_ON_PLAN` in HireIris-AI  
- **Backend actual:** `AI_CREDITS_EXHAUSTED` → **402** (`route-guards.ts`, `ai-credits.ts`)  
- **Steps:** Call `POST /api/v1/ai/query` on a Lite/exhausted org with valid JWT  
- **Expected (Flutter docs):** `403 AI_DISABLED_ON_PLAN`  
- **Actual (backend source):** Credit exhaustion / pause model, not that code  
- **Root cause:** Flutter product messaging ahead of backend enum  
- **Fix (needs approval):** Backend emit `AI_DISABLED_ON_PLAN` for Lite/zero-credit plans **or** Flutter map `AI_CREDITS_EXHAUSTED` / paused and stop claiming the missing code  

#### ISSUE-AI-02 — UI text claims backend 403 without live proof [High]
- **Screen:** Ask IRIS blocked state  
- **Path:** `ask_iris_screen.dart:88-92`  
- **Severity:** High (accuracy)  
- **Expected:** Only show codes confirmed by live response  
- **Actual:** Static string always says backend returns `403 AI_DISABLED_ON_PLAN`  
- **Root cause:** Hardcoded copy  
- **Fix:** Soften copy to “disabled on Lite”; show API code only after a real 403/402  

#### ISSUE-AI-03 — Drawing AI metadata path still present in ApiService [Medium]
- **Path:** `api_service.dart` (~2304+) posts `/ai/query` for drawing metadata  
- **Severity:** Medium  
- **Expected:** Lite uploads never call AI  
- **Actual:** CODE path exists; Lite UI may still invoke depending on call sites — **UNTESTED** live  
- **Fix:** Gate all `/ai/*` callers with `LitePlan` / persona checks  

---

## 3. Backend and API Audit

**Status: FAIL**

### Verified
- Auth: Supabase session + `Authorization: Bearer` (`api_client.dart`, `api_service.dart`).
- Native mobile header `X-IRIS-Client: mobile` for SE platform access.
- Many site/project/finance APIs align with HireIris `/api/v1/projects|sites|...`.
- Purchase Orders intentionally treated as disabled on Lite (`purchaseOrdersDisabled` / 403 MODULE_DISABLED handling).

### Issues

#### ISSUE-API-01 — `/api/v1/lite/*` routes missing in HireIris [Critical]
- **Module:** Dashboard overview, Learning, remote calculators  
- **Path (Flutter):** `lib/core/api/lite_api.dart:17-44`  
  - `GET /lite/overview`  
  - `GET /lite/learning`  
  - `GET /lite/learning/{slug}`  
  - `POST /lite/calculators/compute`  
- **Backend:** **0** files under `apps/web/app/api/v1/lite`  
- **Steps:** Authenticated `GET /api/v1/lite/overview` against production/repo  
- **Expected:** 200 + Lite overview payload  
- **Actual (source):** Route does not exist → typical Next 404  
- **Impact:** Dashboards soft-fail overview (empty KPIs from API); Learning `_load` errors unless catch falls back (org admin falls back to curated guides only when rows empty after success — failure sets `_error`)  
- **Root cause:** Flutter Lite API client written without matching HireIris routes in this repo  
- **Fix (approval required):** Implement HireIris `/lite/*` **or** remap Flutter to existing org/site endpoints + local learning data  

#### ISSUE-API-02 — Notifications PUT/GET may be thin [Medium]
- **Path:** `LiteApi.notifications` → `/notifications`  
- **Backend:** HireIris has notifications API (1 route) but **no notifications page**  
- **Severity:** Medium  
- **Status:** Integration **UNTESTED** live  

#### ISSUE-API-03 — Trade bill / weekly report action verbs [Medium]
- **Status:** CODE present in `lite_api.dart`; live 422/success **UNTESTED** this pass  
- **Note:** Prior verification docs already flagged confirming PATCH action values  

---

## 4. Role-Based Audit

**Status: PASS with issues**

### Catalog matrix (CODE + unit tests VERIFIED)

| Role | Finance modules | Trade Bills | SE mobile-only | Primary evidence |
|---|---|---|---|---|
| Organisation Admin | Yes | Yes | No | `lite_modules.dart`, catalog test |
| Design Team | No | No | No | catalog + navigator block test |
| Project Manager | Yes, RBAC-gated | Gated | No | `authorizedModules` |
| Accounts Manager | Yes | Yes | No | catalog |
| Site Engineer | No | No | Yes | persona + AuthGate + platform-access |

### Issues

#### ISSUE-RBAC-01 — `platform_super_admin` resolved as Organisation Admin Lite [High]
- **Path:** `lite_persona.dart:70`  
- **Expected:** Platform console / non-tenant Lite shell  
- **Actual:** Maps into Org Admin Lite experience  
- **Severity:** High (privilege confusion)  
- **Fix:** Exclude platform super admin from LitePersona or dedicated gate  

#### ISSUE-RBAC-02 — Sidebar permission test broken [High] (quality/regression)
- **Path:** `test/lite_sidebar_permission_test.dart`  
- **Error:** `AppPermission.ZoneView`, `LitePersona.ZoneManager` undefined  
- **Expected:** Test compiles and asserts Design/SE never see Trade Bills in sidebar  
- **Actual:** Fail to load  
- **Root cause:** Incomplete Project↔Zone rename in tests  
- **Fix:** Rename to `projectView` / `projectManager`  

#### ISSUE-RBAC-03 — Design Team “Sites” in catalog vs web `SITE_VIEW_ROLES` [Medium]
- **CODE:** Flutter Design catalog includes Sites; web site-view set excludes architect  
- **Severity:** Medium  
- **Fix:** Rely on API 403 + hide empty; or remove Sites for Design if never assigned  

---

## 5. IRIS Lite Subscription Audit

**Status: FAIL**

### Flutter claims (CODE)
- Plan id `lite_500`, ₹500/mo, ₹5,000/yr, 0 AI credits (`lite_plan.dart`)
- UI: “Unlimited Zones & Sites”, “Unlimited Users”, “10 GB File Storage” (`lite_plan_billing_screen.dart:511-522`)
- `_formatLimitLabel` treats null/≤0 as **Unlimited** (`lite_plan_billing_screen.dart:118-129`) — can **overstate** limits when API omits fields

### Backend reality (CODE)
- No `lite_500` seed; plans are free_trial / base (₹3000, limited) / standard / premium / enterprise  
- ₹500 = registration fee (`REGISTRATION_FEE_PAISE`), not subscription  
- AI credits per plan; exhaustion → `AI_CREDITS_EXHAUSTED` 402  

### Issues

#### ISSUE-SUB-01 — Product plan not in backend seed [Critical]
- **Screen:** Plan & Billing  
- **Expected:** Real `lite_500` entitlements from API  
- **Actual:** Client constants + “Unlimited” fallbacks  
- **Fix:** Create/activate plan row via Super Admin / migration (approved) and bind UI to API limits only  

#### ISSUE-SUB-02 — Unlimited labels without authoritative API limits [High]
- **Path:** `lite_plan_billing_screen.dart:118-129`, `:511-520`  
- **Risk:** Shows Unlimited when limit missing  
- **Fix:** Show “Not available” / API value only; never invent Unlimited  

#### ISSUE-SUB-03 — Expiry/renewal live accuracy [UNTESTED]
- Billing portal link launch CODE present; live subscription lifecycle fields **UNTESTED**  

---

## 6. Module functionality matrix

| Module | Screen opens (CODE/widget) | Live CRUD this pass | Notes |
|---|---|---|---|
| Dashboard (5 roles) | VERIFIED widget tests | UNTESTED | Overview API `/lite/overview` missing |
| Operations | CODE wired Org Admin/PM | UNTESTED | Uses ERP `OperationsScreen` |
| Projects / Zones | CODE | UNTESTED | |
| Sites | CODE | UNTESTED | |
| Drawings | CODE + superseded banner | UNTESTED | |
| Daily Logs / Summary | CODE | UNTESTED | Offline outbox CODE |
| Headcount | CODE + 14 trades | UNTESTED | |
| Cement | CODE + closing formula | UNTESTED | |
| Site Checks / Photos | CODE | UNTESTED | GPS/SHA anti-mock CODE |
| Weekly / 14-day / Monthly / Enterprise reports | CODE | UNTESTED | |
| Trade Bills | CODE + finance gates | UNTESTED | |
| Purchase & Storage | CODE + PO disabled handling | UNTESTED | |
| Team | CODE | UNTESTED | |
| Learning | CODE + local civil content | Likely fails `/lite/learning` | ISSUE-API-01 |
| Calculators | VERIFIED on-device widgets | N/A (local) | Remote compute unused by UI engine |
| Notifications | CODE | UNTESTED | |
| Plan & Billing | CODE | UNTESTED | ISSUE-SUB-* |
| Workforce / Approvals / full Finance ERP | Not first-class Lite modules | — | Available via Operations/ERP only where nav allows |
| Ask IRIS | Blocked for Lite CODE | — | ISSUE-AI-* |

**Rule applied:** Visibility ≠ working. Live CRUD marked UNTESTED unless executed.

---

## 7. Security Audit

**Status: PASS with issues**

### Verified (CODE / unit)
- No `service_role` in publishable key path; provider throws if detected (`supabase_client_provider.dart`, tests).
- JWT Bearer on Dio/http clients.
- SE `WEB_ACCESS_BLOCKED` membership + Flutter web shell + HireIris platform-access.
- Finance scrubbing on dashboard overview for non-finance personas.
- Design/SE Trade Bills blocked in catalog + navigator tests (VERIFIED).
- Mock photo hash rejected in upload path (`api_service.dart`).

### Issues

#### ISSUE-SEC-01 — Platform Super Admin in Lite Org Admin [High]
- See ISSUE-RBAC-01  

#### ISSUE-SEC-02 — RLS / org isolation live probes [UNTESTED]
- Not executed against production DB this pass  

#### ISSUE-SEC-03 — Financial data in notifications filter [CODE]
- `lite_notifications_screen.dart` filters when `!canAccessFinance` — good; completeness **UNTESTED**  

---

## 8. Flutter Quality Audit

**Status: FAIL at repository level; lib production code analyzer-clean of errors**

### Executed
| Command | Result |
|---|---|
| `flutter analyze` | 627 issues — mostly `test/**` Zone* breakage |
| `flutter analyze lib` | 0 errors, 22 warnings |
| Lite role/messaging/dashboard/prompt3/membership tests | 28 pass, 1 compile-fail (`lite_sidebar_permission_test`) |
| Android debug build | In progress / see follow-up note |
| iOS build | UNTESTED |

### Issues

#### ISSUE-QA-01 — Mass obsolete Zone* symbols in tests [High]
- **Paths:** `test/single_database_master_integration_test.dart`, site_*_modal_test, workforce_*_test, `lite_sidebar_permission_test.dart`, etc.  
- **Severity:** High (CI/analyze gate)  
- **Fix:** Bulk rename ProjectId/projectView after approval  

#### ISSUE-QA-02 — `users_screen.dart` dead code warnings [Low]
- Analyzer warnings ~1084+  

#### ISSUE-QA-03 — Android/iOS release validation [UNTESTED / pending]
- Debug APK build started during audit; treat as incomplete until green log captured  

---

## Prioritized correction plan (await approval)

1. **P0 — API truth:** Remap or implement `/lite/*` endpoints; stop calling non-existent routes.  
2. **P0 — Subscription truth:** Stop advertising Unlimited/`lite_500` unless backend plan exists; bind UI to API limits.  
3. **P0 — AI contract:** Align Flutter with `AI_CREDITS_EXHAUSTED` / real plan disable, or add backend `AI_DISABLED_ON_PLAN`.  
4. **P1 — Test hygiene:** Fix Zone* → Project* in tests; restore sidebar permission test.  
5. **P1 — RBAC:** Remove `platform_super_admin` from Lite Org Admin mapping.  
6. **P2 — Live E2E:** Five-role login CRUD matrix against production with evidence.  
7. **P2 — Messaging migration + settings split.**  
8. **P3 — Android/iOS release builds in CI.**  

---

## What was intentionally not claimed

- No PASS on live CRUD, RLS, storage uploads, payment renewal, or production AI 403 without execution.  
- No code fixes applied in this audit (per instructions).  
- HireIris Expo `apps/mobile` is out of Flutter Lite scope except noted as separate client.

---

## Sign-off

| Item | Value |
|---|---|
| Auditor mode | Read-only audit |
| Code changes during audit | **None** |
| Waiting for | Explicit approval before implementing P0–P3 fixes |

**Final goal status:** Evidence-based audit delivered. Highest blockers are **missing `/lite/*` APIs**, **subscription claim vs backend seed**, and **AI error-code mismatch**.
