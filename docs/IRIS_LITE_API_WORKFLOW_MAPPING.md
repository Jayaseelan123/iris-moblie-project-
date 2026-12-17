# IRIS Lite — API Workflow Mapping

**Flutter client:** `lib/core/api/lite_api.dart` + `ApiService`  
**Backend tree inspected:** HireIris-AI `apps/web/app/api/v1` (**185** route files)  
**Legend:** PRESENT = route file(s) exist · MISSING = 0 matching routes in HireIris source · CLIENT = Flutter-only / on-device

---

## 1. LiteApi endpoint matrix

| Operation | Flutter path | HireIris | Workflow impact |
|---|---|---|---|
| Overview | `GET /lite/overview` | **MISSING** | Overview must not claim live Lite overview payload |
| Learning list | `GET /lite/learning` | **MISSING** | Curated local guides still work; server list optional |
| Learning by slug | `GET /lite/learning/{slug}` | **MISSING** | Same |
| Calculator compute | `POST /lite/calculators/compute` | **MISSING** | Prefer on-device `CivilCalculatorEngine` |
| Notifications | `GET/PUT /notifications` | Verify existing notifications routes | PARTIAL |
| Daily headcount | `GET/PUT /sites/{id}/daily-headcount` | **MISSING** | Save/sync BLOCKED |
| Cement register | `GET/PUT /sites/{id}/cement-register` | **MISSING** | Save/sync BLOCKED |
| Daily log | `GET /sites/{id}/daily-log` | **MISSING** as named (web uses `daily-reports` family) | Remap or BLOCKED |
| Weekly reports CRUD/submit/ack | `/projects/{id}/weekly-reports…` | **MISSING** | BLOCKED |
| Trade bills CRUD/submit/decide | `/projects/{id}/trade-bills…` | **MISSING** | BLOCKED |
| Project documents | `GET /projects/{id}/documents` | **PRESENT** | Drawings list OK |
| Document versions | `GET …/documents/{id}/versions` | **PRESENT** | Revision history OK |
| Project sites | `GET /projects/{id}/sites` | **PRESENT** | Zone→sites OK |

---

## 2. Related PRESENT site/project APIs (web field hub)

Use these as the truthful backend for field ops when remapping (do not invent new tables here):

| Family | Path prefix |
|---|---|
| Site dashboard | `/sites/{siteId}/dashboard`, `/today` |
| Updates / progress | `/updates`, `/progress` |
| Daily reports | `/daily-reports`, `/generate`, `/confirm` |
| Photos | `/photos`, `/photos/{id}/download` |
| Materials | `/materials`, `/materials/catalog` |
| Attendance / workers | `/attendance`, `/workers` |
| Expenses | `/expenses…` |
| Decisions / evidence | `/decisions…` |
| Issues / RFIs | `/issues`, `/rfis` |
| Report export | `/reports/export` |
| Document upload | `/projects/{projectId}/documents` (+ versions) |

---

## 3. Auth / membership / plan

| Concern | Flutter | HireIris |
|---|---|---|
| Login / me | Auth + membership fetch | `/api/v1/auth/login`, `/auth/me` |
| Invitations | `ApiService` live invitation APIs | Invitation routes under auth/org |
| Plan display | `lite_500` constants | Seeded plans ≠ `lite_500` |
| AI disabled code | Expects `AI_DISABLED_ON_PLAN` | Uses credits / `AI_CREDITS_EXHAUSTED` |

---

## 4. Offline / idempotency

Flutter uses `LiteOfflineStore` + `clientEventId` for photo/headcount/cement outbox.  
**Without matching backend routes**, offline flush cannot complete successfully for headcount/cement.

---

## 5. HireIris closest counterparts (from web source audit)

**Source:** [Explore HireIris web roles](e808f2d2-83fa-466e-aa20-945265032676) — `apps/web` has **no** Lite five-role module catalog and **no** `lite_500` plan. Remap table is evidence-based, not implemented yet.

| Flutter Lite concept | HireIris closest (PRESENT) | Notes |
|---|---|---|
| Daily log | `/sites/{id}/daily-reports` (+ confirm/generate), `/updates`, `/today` | Not `/daily-log` |
| Headcount (14 trades) | `/sites/{id}/attendance`, `/workers`; UI QuickCapture type `headcount` | No `daily-headcount` route |
| Cement register | `/sites/{id}/materials`, `.../materials/catalog` | No cement-register route |
| Weekly reports | `/sites/{id}/reports/export`, org/project `operational-rollup`, `analytics/variance` | No weekly-reports entity |
| Trade bills | `/organizations/{orgId}/supplier-bills`, subcontractor claims/invoices | No `trade-bills` route; Finance UI `/finance/bills` |
| Purchase | org/project `purchase-orders`, vendors, goods-receipts | Present; may be plan-gated |
| Storage quota | Plan `storageMb` via `lib/subscriptions/storage.ts` | No `/api/v1/storage` CRUD module |
| Learning | — | **Absent** on web |
| Notifications | `/api/v1/notifications` | Present |
| Drawings | `/projects/{id}/documents*` (+ versions, drawing-analysis) | Present |
| Plan | Seeded `free_trial` / `base` / `standard` / `premium` / `enterprise` | Closest “lite-like” commercial row: **`base`** (finance modules off) — not `lite_500` |

### Recommended mapping policy (no backend rewrite in UI phase)

1. **Keep UI** for missing Lite endpoints but surface honest errors from `AppFailure`.  
2. **Do not** fabricate successful saves when API 404s.  
3. Remap Flutter clients to HireIris counterparts **only after** product/API contract approval (do not silently change payloads).  
4. Calculators: stay on-device; ignore missing `/lite/calculators/compute` for UX.  
5. Learning: ship curated content; treat `/lite/learning` as optional enrichment.  
6. Drawings: continue on **PRESENT** document APIs.

---

## 6. Verification checklist (authorized test env)

- [ ] Call each PRESENT endpoint with role JWT — confirm 200 shape.  
- [ ] Call each MISSING path — confirm 404 (or document if production differs from this source tree).  
- [ ] Capture real AI error code on Lite org.  
- [ ] Mark workflows PASSED only when load→mutate→reload succeeds.
