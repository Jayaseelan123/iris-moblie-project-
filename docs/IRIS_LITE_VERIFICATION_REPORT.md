# IRIS Lite — Post-Implementation Verification Report

**Date:** 2026-12-05  
**Scope:** Flutter app only (`fudho_app`)  
**Constraints honored:** No DB / RLS / Storage / Next.js / API-contract / payment changes. No redesign.

Evidence classes used in this report:

| Label | Meaning |
|-------|---------|
| **RUNTIME** | Command executed in this verification session |
| **PRIOR-RUNTIME** | Successfully executed in an earlier Prompt 2/3 session on this machine |
| **CODE** | Static code audit of current sources |
| **NOT RUN** | Blocked (credentials, device, or disk) |

---

## 1. Completed features (CODE + PRIOR-RUNTIME)

| Feature | Evidence |
|---------|----------|
| Five distinct Lite role shells + dashboards | CODE: `lite_persona.dart`, `lite_role_shell.dart`, 5 dashboard files; router `_RoleAwareHome` |
| Role-specific module catalogs / bottom nav | CODE: `lite_modules.dart` |
| Lite API client for overview, learning, calculators, notifications, headcount, cement, daily-log, weekly reports, trade bills, documents/versions | CODE: `lite_api.dart` + screens |
| Headcount exactly 14 trades, no PII fields | CODE + PRIOR-RUNTIME unit test |
| Cement `Opening + Received − Used`, block negative close | CODE: `lite_cement_screen.dart` |
| Drawing list, revisions, SUPERSEDED banner, upload (online) | CODE: `lite_drawings_screen.dart` |
| Live camera + GPS + timestamp + `clientEventId` photos | CODE: `lite_daily_log_screen.dart` |
| Offline outbox (pending/syncing/completed/failed/conflict) | CODE: `lib/core/offline/*` |
| Idempotency via `clientEventId` / Idempotency-Key | CODE: `IrisApi.sendIdempotent`, Lite writes |
| Financial gate for Design / Site Engineer | CODE + PRIOR-RUNTIME unit test |
| PM Trade Bills permission gate | CODE: `authorizedModules` + trade bills screen |
| AI disabled on Lite personas / plan constants | CODE: `showAi => false`, `LitePlan`, Ask IRIS block |
| Legal website links (terms / privacy / delete-account) | CODE: `lite_plan.dart`, `profile_screen.dart` |
| Logout / org-switch clears Lite sensitive cache | CODE: `app_state.dart` |
| Site Engineer mobile-only (web blocked) | CODE: `LiteRoleHome` + `kIsWeb` |

---

## 2. Features that failed / could not be proven this session

| Item | Result | Evidence |
|------|--------|----------|
| Re-run Lite unit tests (this session) | **FAILED** | Disk full: Flutter could not copy `.dill` test artifacts (`errno = 112`) |
| Android release / debug APK build (this session) | **NOT RUN / previously FAILED** | C: ≈ **0.07 GB** free; prior debug APK failed with Gradle “not enough space on the disk” |
| Live login against production for all 5 roles | **NOT RUN** | No authenticated production sessions provided in this verification pass |
| Live offline sync on a physical device | **NOT RUN** | Requires mobile device + network toggle |
| Live camera/GPS photo upload | **NOT RUN** | Requires device permissions + backend |
| Live Trade Bill / Weekly Report PATCH actions against production | **NOT RUN** | Action enum names must match production; only CODE-wired |
| Drawing offline upload | **GAP** | `LiteOutboxKind.drawingUpload` exists but upload path is online-only |

---

## 3. API integration status

| Area | Status | Notes |
|------|--------|-------|
| Auth / tokens | CODE wired | Existing `ApiClient` + Supabase session; 401 refresh path retained |
| Org / Zone / site selection | CODE wired | Lite shell uses `AppState` Zones/sites; Zones/Sites/Team open existing ERP screens |
| Lite endpoints | CODE wired | See `lite_api.dart` paths under `/api/v1` |
| Storage / photos | CODE wired | `POST /sites/:siteId/photos` via multipart + `clientEventId` |
| Backend live smoke | **NOT RUN** this session | Cannot claim production connectivity without a live authenticated call |

**Client methods present but unused by Lite UI:** `updateNotifications`, `ZoneSites`.

---

## 4. Five role testing results

| Role | Dashboard / nav | Modules | This session |
|------|-----------------|---------|--------------|
| Organization Admin | Dedicated | Includes Trade Bills | CODE only |
| Design Team | Dedicated | No Trade Bills; daily log read-only | CODE + PRIOR unit catalog |
| Zone Manager | Dedicated | Trade Bills stripped without finance perms | CODE + PRIOR unit catalog |
| Accounts Manager | Dedicated | Finance-focused catalog | CODE only |
| Site Engineer | Dedicated; web blocked | Headcount/cement/daily; no finance | CODE + PRIOR unit catalog |

**Verdict:** Role matrix is **CODE-verified**. Independent live login for each role is **NOT RUN** in this verification.

**Known UI gap (CODE):** `lite_overview_screen.dart` builds its module grid from raw `modulesFor(persona)` and does **not** apply PM `authorizedModules` finance filtering (shell / navigator / home grid do). Unauthorized PM could still see a Trade Bills tile on that secondary overview screen (open still blocked by navigator/API).

---

## 5. Security testing results

| Check | Result | Evidence |
|-------|--------|----------|
| Design cannot access Trade Bills module | CODE + PRIOR unit | Catalog + `allows()` |
| Site Engineer cannot access Trade Bills | CODE + PRIOR unit | Catalog + dashboard banner |
| `FORBIDDEN_FINANCIAL_ACCESS` mapped | CODE + PRIOR unit | `AppFailure` → dedicated type |
| Backend 403 still authoritative on finance APIs | CODE | Screen/API rethrow; sync marks 401/403 failed |
| AI disabled for Lite personas | CODE | `showAi`, Ask IRIS gate, `AI_DISABLED_ON_PLAN` |
| No service_role in app | CODE | Existing Supabase provider guards |
| Sensitive Lite cache cleared on logout | CODE | `clearSensitive()` |
| Live unauthorized-access probe with real tokens | **NOT RUN** | — |

---

## 6. Offline testing results

| Check | Result | Evidence |
|-------|--------|----------|
| Outbox model + encode/decode | CODE + PRIOR unit | `lite_prompt3_security_offline_test` (prior pass) |
| Headcount/cement queue when offline | CODE | Screens enqueue + draft persist |
| Photo queue with file + `clientEventId` | CODE | Daily log offline path |
| Sync statuses + Sync now banner | CODE | Role shell |
| Conflict if server newer / HTTP 409 | CODE | `LiteSyncService` |
| Duplicate prevention via same `clientEventId` | CODE | `enqueue` replaces same event id |
| Device offline E2E | **NOT RUN** | Disk + no device session |

---

## 7. Flutter analyzer results

| Command | Result | Evidence |
|---------|--------|----------|
| `flutter analyze lib/features/lite lib/core/offline lib/core/lite lib/core/api/lite_api.dart lib/core/errors/app_failure.dart lib/app/router/app_router.dart` | **No issues found** (ran ~8.1s) | **RUNTIME** this session |

---

## 8. Android build status

| Item | Status |
|------|--------|
| Release signing config present | CODE: `android/app/build.gradle.kts` has `signingConfigs.release` and `buildTypes.release` |
| `flutter build apk --release` | **NOT RUN** this session (insufficient disk) |
| Prior `flutter build apk --debug` | **FAILED** — Gradle disk full |

---

## 9. Files modified during this verification

**None.** Verification-only pass (report written under `docs/`).

Report file added: `docs/IRIS_LITE_VERIFICATION_REPORT.md`.

---

## 10. Remaining issues and recommended next actions

1. **Free ≥5–10 GB on C:** then re-run:
   - `flutter test test/lite_role_catalog_test.dart test/lite_prompt3_security_offline_test.dart`
   - `flutter build apk --release`
2. **Live five-role E2E** on a device/emulator with production credentials (login, modules, finance denials, AI off, photo, headcount, cement, offline sync).
3. **Before release fix (small, Flutter-only):** apply `authorizedModules` in `lite_overview_screen.dart` so unauthorized PM cannot see Trade Bills tiles there.
4. Clarify whether drawing uploads must be offline-queued; today they are online-only.
5. Confirm production accepts weekly-report / trade-bill PATCH `action` values (`submit`, `acknowledge`, `approve`, `reject`) — do not change backend; adjust Flutter only if responses show 422.
6. **Release signing hygiene:** `android/app/build.gradle.kts` falls back to hardcoded keystore password defaults when `key.properties` is missing. Before production, ensure `key.properties` is present locally and defaults are not relied on / not committed as secrets.

---

## Executive verdict

**Ready for production release: NO — not yet.**

What is solid: analyzer clean on Lite paths; architecture and security gates are present in code; earlier unit tests passed when disk allowed.

What blocks release claim: this session could not re-run unit tests or Android release build (disk full), and live five-role / offline / camera verification against the real backend was not executed.
