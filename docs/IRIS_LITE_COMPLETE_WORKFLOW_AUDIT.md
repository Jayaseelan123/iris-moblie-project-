# IRIS Lite — Complete Workflow Audit

**Audit date:** 2026-12-15  
**Web source of truth:** `HireIris-AI` (`apps/web`) · https://hire-iris-ai.vercel.app  
**API base:** https://hire-iris-ai.vercel.app/api/v1  
**Flutter product:** `fudho_app` IRIS Lite  
**Method:** Static source inspection of both repositories. Live five-role E2E against production was **not** executed in this pass.  
**Rule:** No invented modules, fields, statuses, or endpoints.

---

## 1. Quantitative inventory (counted, not estimated)

| Asset | Count | Evidence |
|---|---:|---|
| Web UI `page.tsx` routes | **38** | `apps/web/app/**/page.tsx` |
| Web API `route.ts` under `/api/v1` | **185** | `apps/web/app/api/v1/**/route.ts` |
| Web dashboard workspaces | **6** | `lib/dashboard/role-workspace.ts` |
| Canonical tenant roles (non-platform) | **13** | `lib/auth/roles.ts` / `canonical-permissions.ts` |
| IRIS Lite Flutter personas | **5** | `lib/features/lite/lite_persona.dart` |
| Flutter `LiteModule` enum values | **23** | `lib/features/lite/lite_modules.dart` |
| Flutter Lite feature Dart files | **62** | `lib/features/lite/**/*.dart` |
| Drawer catalog slots | **Full authorized `_catalog` groups** | `lite_sidebar_drawer.dart` — ISSUE-NAV-01 fixed (was 10-item `_orderedTen` lock) |
| HireIris `/api/v1/lite/**` routes | **0** | Glob under HireIris `app/api/v1` |
| HireIris `daily-headcount` routes | **0** | Glob |
| HireIris `cement-register` routes | **0** | Glob |
| HireIris `trade-bills` routes | **0** | Glob |
| HireIris `weekly-reports` routes | **0** | Glob |
| HireIris `AI_DISABLED_ON_PLAN` matches | **0** | Repo grep |
| Seeded plan id `lite_500` | **Absent** | Subscription plan seeds use free_trial/base/standard/premium/enterprise |

---

## 2. Architecture truth (do not blur)

### Web (HireIris)
- Next.js App Router + topbar (`Navbar.tsx`), **not** a sidebar product shell and **not** a five-role Lite module catalog.
- Role → workspace via `resolveDashboardWorkspace` (`role-workspace.ts`); Design Team (`architect_design_engineer`) and PM share workspace `project-manager`.
- Field ops hub is **`/sites/[siteId]`** (photos, materials, expenses, decisions, RFIs, daily-reports APIs).
- Finance/procurement/workforce are **gated** by role + `advancedFinanceModules` + plan modules.
- Site Engineer is web-blocked unless `X-IRIS-Client: mobile` → `/mobile-only` (`platform-access.ts`).
- Seeded plans: `free_trial`, `base`, `standard`, `premium`, `enterprise` — **no** `lite_500` (0 repo hits). Closest lite-like commercial row: **`base`** (finance modules off).
- Separate Expo mobile app exists under `apps/mobile` — **not** the Flutter Lite product.
- Web exploration evidence: [Explore HireIris web roles](e808f2d2-83fa-466e-aa20-945265032676).

### Flutter IRIS Lite (`fudho_app`)
- Five distinct personas with catalogs in `LiteModuleCatalog`.
- Drawer + ≤5 bottom tabs (`lite_role_shell.dart`, `lite_sidebar_drawer.dart`).
- Navigator map: `LiteNavigator.open` → screen widgets (`lite_navigator.dart`).
- Client marketing plan: `lite_500` / ₹500 / ₹5,000 / 0 AI (`lite_plan.dart`).
- `LiteApi` calls several **Lite-named endpoints that are not present** in HireIris source (see §5).

---

## 3. Five Lite roles — identity map

| Product label | Canonical role id(s) | Web workspace | Flutter persona |
|---|---|---|---|
| Organisation Admin | `organization_owner`, `organization_admin` | `admin` | `organizationAdmin` |
| Design Team | `architect_design_engineer` | `project-manager` (shared workspace bucket) | `designTeam` |
| Zone / Project Manager | `project_manager` | `project-manager` | `projectManager` |
| Accounts Manager | `finance_manager` | `finance` | `accountsManager` |
| Site Engineer | `civil_site_engineer` | `site-engineer` (+ web `/mobile-only`) | `siteEngineer` |

Evidence: `role-workspace.ts`, `lite_persona.dart` `LitePersonaResolver`.

---

## 4. Web top-level navigation (source)

Default tenant links (`Navbar.tsx`):

1. Dashboard → `/dashboard`  
2. Operations → `/operations`  
3. Projects → `/projects`  
4. Sites → `/sites`  
5. Finance → `/finance/invoices` *(role + advanced finance + plan.finance)*  
6. Procurement → `/procurement` *(role + advanced finance + plan.procurement)*  
7. Workforce → `/workforce` *(role + advanced finance + plan.finance)*  
8. Claims → `/finance/claims` *(gated)*  
9. Approvals → `/approvals` *(gated)*  
10. Team → `/team` *(hidden for field-only UI roles)*  
11. Audit Logs → `/settings/audit-logs` *(admin/auditor)*  

Account menu: Plan (owner/admin), Team (non-field), Sign out.

**Not top-level web pages:** Learning, Civil Calculators, Headcount (14-trade), Cement Register, Flutter Trade Bills wizard, Purchase/Storage Lite report packs, Notifications center, Profile page. Those are Flutter Lite modules and/or site/project API capabilities — not Navbar destinations.

---

## 5. Critical API / subscription mismatches (BLOCKED for claiming parity)

Flutter `LiteApi` targets (among others):

| Flutter path | Present in HireIris source? |
|---|---|
| `GET /lite/overview` | **No** |
| `GET /lite/learning` | **No** |
| `POST /lite/calculators/compute` | **No** (Flutter also has on-device calculators) |
| `GET/PUT /sites/{id}/daily-headcount` | **No** |
| `GET/PUT /sites/{id}/cement-register` | **No** |
| `…/projects/{id}/weekly-reports` | **No** |
| `…/projects/{id}/trade-bills` | **No** |
| `GET /projects/{id}/documents` (+ versions) | **Yes** |
| `GET /sites/{id}/photos` | **Yes** |
| `GET /notifications` | Verify against HireIris notifications routes (not Lite-prefixed) |

Subscription truth:

| Claim (Flutter / Lite docs) | HireIris evidence |
|---|---|
| Plan id `lite_500` | **Not** in seeded plan IDs |
| `403 AI_DISABLED_ON_PLAN` | **0** matches; backend uses AI credits / `AI_CREDITS_EXHAUSTED` (402) model |
| Unlimited projects/sites/users | Depends on actual org subscription row — not proven as Lite seed |

**Implication:** UI may present workflows, but end-to-end “save → server → reload” for missing routes is **BLOCKED** until backend ships those handlers or Flutter remaps to existing site/project APIs.

---

## 6. Module workflow families (cross-role)

| Family | Web entry / hub | Flutter Lite entry | Status |
|---|---|---|---|
| Dashboard / Overview | `/dashboard` | `LiteModule.overview` | PARTIAL (different shells) |
| Operations | `/operations` | `LiteModule.operations` | PARTIAL |
| Projects / Zones | `/projects` → `[projectId]` (+ 7 workflow steps) | `projects` / Zones UI | PARTIAL (Flutter shallower) |
| Sites | `/sites` → `[siteId]` hub | `sites` + daily ops screens | PARTIAL |
| Team | `/team` | `team` (`LiteTeamRolesScreen`) | PARTIAL |
| Drawings / Documents | Project documents APIs + UI | `drawings` vault/viewer | PARTIAL |
| Daily ops / photos | Site hub + photos/daily-reports APIs | dailyLogs / headcount / cement / photos | PARTIAL / BLOCKED on missing Lite routes |
| Reports | Site export + ops rollup + finance | weekly + purchase/storage reports + reporting/ | PARTIAL / BLOCKED for weekly-reports API |
| Trade Bills | Web supplier bills / finance (gated) ≠ Lite trade-bill wizard | `tradeBills` | PARTIAL / BLOCKED (no trade-bills API in HireIris) |
| Purchase / Storage | Procurement + site materials | purchase/storage Lite screens | PARTIAL |
| Learning / Calculators | **No** web pages | learning + calculators | Flutter-only (N/A on web nav) |
| Notifications | Limited web surfaces | `notifications` | PARTIAL |
| Settings / Plan / Profile | `/plan`, `/billing`, audit logs, account menu | plan billing / profile | PARTIAL |

---

## 7. Special workflow audit summary

### 7.1 Projects & Sites
**Web:** Projects list → project overview → optional Takeoff/Specs/BOQ/Estimates/Budget/Variance → Sites list → site dashboard (activities, materials, issues, RFIs, decisions, photos, expenses).  
**Flutter:** Zones/Sites screens + project details patterns; not full cost workflow.  
**Gap:** Do not claim takeoff→budget parity on Lite.

### 7.2 Drawings
**Web/API:** `/api/v1/projects/{projectId}/documents` + versions.  
**Flutter:** Drawing vault, revision panel, superseded banner `SUPERSEDED — DO NOT USE FOR EXECUTION` (present in Lite widgets/screens).  
**Gap:** Upload/revision UX exists in Flutter; live parity depends on document APIs (present) not Lite routes.

### 7.3 Daily Operations
**Web:** Site hub + `daily-reports`, `photos`, `attendance`, `materials`; QuickCapture modal supports type `headcount` → attendance APIs.  
**Flutter:** Daily log, headcount (14 trades), cement (Closing = Opening + Received − Used), photo capture.  
**Gap:** Flutter-named headcount/cement/daily-log routes **missing**; closest remaps are attendance/workers, materials, daily-reports — **contract required** before client remap. Until then persistence parity is **BLOCKED**.

### 7.4 Site Photos
**Web:** Proof photo gallery + QuickCapture + `/sites/{id}/photos`.  
**Flutter:** Live camera + GPS caption metadata + offline outbox patterns in daily log.  
**Rule:** Do not claim SHA-256 “authenticity proof” unless checksum path is actually executed and verified for that upload.

### 7.5 Reports
**Web:** Site `reports/export`, operational rollup, analytics variance; **no** weekly-reports entity.  
**Flutter:** Weekly reports + purchase/storage period reports + additional reporting screens.  
**Gap:** Project weekly-reports API **missing**; do not invent weekly periods without backend approval.

### 7.6 Trade Bills
**Web:** Finance **Supplier bills** `/finance/bills` → org `supplier-bills` (and claims/invoices) — **not** a `trade-bills` module.  
**Flutter:** Draft → submit → decide/settle UI under Lite Trade Bills.  
**Gap:** `/trade-bills` API **missing** → workflow UI without proven backend; remap only after contract to supplier-bills.

### 7.7 Purchase & Storage
**Web:** Procurement + purchase-orders/vendors/GRN; storage is plan `storageMb` enforcement (no `/api/v1/storage` CRUD).  
**Flutter:** Purchase/storage management + period reports (PO may be disabled on Lite with UI messaging).  
**Gap:** Map carefully to existing procurement/materials APIs; do not invent Lite-only stock ledgers without evidence.

---

## 8. Settings & Profile (do not merge blindly)

| Surface | Web | Flutter Lite |
|---|---|---|
| Plan / subscription | `/plan`, `/billing` (owner/admin) | `LitePlanBillingScreen` for Org Admin settings |
| Audit logs | `/settings/audit-logs` | Outside Lite shell / ERP audit |
| Team | `/team` | Team & Roles screen |
| Account / profile | Account menu | Profile screen via settings tab for non–org-admin |
| Notifications prefs | Limited | Notifications list module |

---

## 9. Deliverable index (this audit package)

1. `IRIS_LITE_COMPLETE_WORKFLOW_AUDIT.md` *(this file)*  
2. `IRIS_LITE_ORGANISATION_ADMIN_WORKFLOWS.md`  
3. `IRIS_LITE_DESIGN_TEAM_WORKFLOWS.md`  
4. `IRIS_LITE_PROJECT_MANAGER_WORKFLOWS.md`  
5. `IRIS_LITE_ACCOUNTS_MANAGER_WORKFLOWS.md`  
6. `IRIS_LITE_SITE_ENGINEER_WORKFLOWS.md`  
7. `IRIS_LITE_SCREEN_NAVIGATION_MAP.md`  
8. `IRIS_LITE_API_WORKFLOW_MAPPING.md`  
9. `IRIS_LITE_FLUTTER_UI_IMPLEMENTATION_PLAN.md`  

Companion prior audits (still valid as inventory): `IRIS_LITE_WEB_MASTER_MODULE_INVENTORY.md`, `IRIS_LITE_COMPLETE_AUDIT_REPORT.md`, role `*_SPEC.md` files.

---

## 10. Readiness classification (workflow layer)

| Area | Classification |
|---|---|
| Role shells / nav catalogs | **PARTIAL** → drawer discoverability **FIXED** (ISSUE-NAV-01); content parity still partial |
| Web Navbar / site hub understanding | **COMPLETE** (docs) |
| Drawings via documents API | **PARTIAL** |
| Daily headcount / cement / weekly reports / trade bills E2E | **BLOCKED** (missing HireIris routes) |
| Lite subscription `lite_500` / `AI_DISABLED_ON_PLAN` truth | **FAILED** vs backend source |
| Learning / Calculators | **COMPLETE** as Flutter-only (web N/A) |
| Live five-role production E2E | **NOT VERIFIED** |

### ISSUE-NAV-01 — Drawer does not list every catalog module — **FIXED**

**Was:** `orderedFlatItems` only emitted a fixed 10-item `_orderedTen` list; period-report modules were also missing from `_catalog`.  
**Now:** Drawer renders authorized `_catalog` groups (Workspace, Zones & Sites, Design, Site Operations, Finance & Reports, Tools, Account) including Operations, Sites, Notifications, Headcount, Cement, Purchase, Storage, period reports, and Settings. `orderedFlatItems` flattens those groups in catalog order. Tests updated accordingly.

**Reported by:** [Explore Flutter Lite catalog](b1cb7979-0955-415a-9efd-02f7a38d335b) (enum count there said 24; measured enum size is **23**).

---

**Next step:** Continue Wave A polish (Overview / Zones / Notifications / Settings), then Waves B–D. Keep missing-API workflows labeled BLOCKED in QA.
