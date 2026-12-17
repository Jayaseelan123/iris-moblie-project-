# IRIS Lite — Complete Audit Summary (`lite_500`)

**Audit Date:** 2026-12-17  
**Workspace:** `fudho_app`  
**Plan:** `lite_500` (₹500/month, ₹5,000/year, 0 AI credits, `aiEnabled = false`)  
**Audit Type:** Evidence-based, audit-only (no code, schema, API, or UI modifications).

## 1. Verification Boundary
- **SOURCE VERIFIED (Flutter):** `lib/features/lite/lite_modules.dart`, `lib/features/lite/lite_navigator.dart`, `lib/features/lite/lite_persona.dart`, `lib/core/auth/rbac_permissions.dart`, `lib/core/lite/lite_plan.dart`, `lib/core/constants/api_endpoints.dart`.
- **AUTOMATED TEST VERIFIED (Mocked / Widget / Unit):** `31/31` tests passed across 11 suites (`task-24375`). Two legacy test files (`test/lite_sidebar_permission_test.dart`, `test/rbac_permissions_test.dart`) fail to compile due to stale `Zone*` symbol names (`BUG-001`).
- **WEB SOURCE (`HireIris-AI`):** `BLOCKED / NOT VERIFIED` — Next.js repository is not present in this workspace (only a prior static inventory doc exists in `docs/iris_lite_master/IRIS_LITE_WEB_MASTER_MODULE_INVENTORY.md`).
- **LIVE API & DATABASE PERSISTENCE:** `BLOCKED / NOT VERIFIED` — no authorised test credentials for the 5 roles and no Drizzle/Supabase backend source or live DB access exist in this workspace.
- **PHYSICAL ANDROID / iOS UI:** `BLOCKED / NOT VERIFIED` — `flutter devices` detected only Chrome and Edge web; no Android/iOS device or emulator connected.

## 2. Five-Role Classification
| Role | Role Identifier(s) | Flutter Modules | Overall Classification |
|---|---|---:|---|
| Organisation Admin | `organization_owner`, `organization_admin` | 18 | **PARTIAL** (Live API/DB/Web **BLOCKED**) |
| Design Team | `architect_design_engineer` | 12 | **PARTIAL** (Live API/DB/Web **BLOCKED**) |
| Project Manager | `project_manager` (`main_engineer_project_manager`) | 14 default / 18 with `finance*` | **PARTIAL** (Live API/DB/Web **BLOCKED**) |
| Accounts Manager | `finance_manager` | 10 | **PARTIAL** (Live API/DB/Web **BLOCKED**) |
| Site Engineer | `civil_site_engineer` | 16 | **PARTIAL** (Live API/DB/Web **BLOCKED**) |
