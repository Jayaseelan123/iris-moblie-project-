# Prompt 3 — Security, Offline Support & Final Testing

Generated from Flutter-only changes in `fudho_app`. Backend / website / DB were not modified.

## 1. Completed Flutter modules

| Area | Status |
|------|--------|
| Five Lite role shells | Done (Prompt 2 + Prompt 3 hardening) |
| Security status mapping (401/403/404/409/422/429/500) | Done (`AppFailure.userMessage`) |
| `FORBIDDEN_FINANCIAL_ACCESS` | Done |
| `AI_DISABLED_ON_PLAN` | Done |
| Offline outbox + cache | Done (`lib/core/offline/*`) |
| `clientEventId` / Idempotency-Key | Done on Lite writes + photos |
| Headcount (14 trades) + cement rules | Done |
| Drawing upload + superseded banner | Done |
| Weekly report draft/submit/ack actions | Done (calls existing contract paths) |
| Trade bill draft/submit/decision + receipts | Done (finance roles only) |
| Legal website links | Done (profile/settings) |
| Lite plan AI disabled | Done (no AI tools in Lite shells) |
| Logout clears Lite sensitive cache | Done |

## 2. Five role-based dashboard verification

| Role | Dashboard routing | Finance blocked | AI hidden | Notes |
|------|-------------------|-----------------|-----------|-------|
| Organization Admin | Dedicated shell + tabs | No | Yes | Trade bills allowed |
| Design Team | Dedicated shell | Yes | Yes | No trade bills module |
| Zone Manager | Dedicated shell | Permission-gated | Yes | Bills only with finance perms |
| Accounts Manager | Dedicated shell | No | Yes | Decision actions present |
| Site Engineer | Dedicated shell; web blocked | Yes | Yes | Mobile-only gate |

**Automated checks:** `test/lite_role_catalog_test.dart`, `test/lite_prompt3_security_offline_test.dart` — passed.

**Live backend E2E with five real accounts:** not fully executed in this session (requires authenticated production sessions). Role routing, catalog gates, and failure-code mapping were verified in unit tests and analyzer.

## 3. API integration report

| Endpoint | Client | Notes |
|----------|--------|-------|
| `GET /lite/overview` | `LiteApi.overview` | Used by dashboards |
| `GET /lite/learning` | `LiteApi.learning` | |
| `POST /lite/calculators/compute` | `LiteApi.computeCalculator` | |
| `GET/PUT /notifications` | `LiteApi` | |
| `GET/PUT /sites/:id/daily-headcount` | `LiteApi` + outbox | `clientEventId` |
| `GET/PUT /sites/:id/cement-register` | `LiteApi` + outbox | `clientEventId` |
| `GET /sites/:id/daily-log` | `LiteApi` | |
| `POST /sites/:id/photos` | `ApiService.uploadSiteMaterialAttachment` | live camera + GPS + `clientEventId` |
| `GET/POST /Zones/:id/weekly-reports` | `LiteApi` | PATCH update for transitions |
| `GET/POST /Zones/:id/trade-bills` | `LiteApi` | PATCH update for decisions |
| `GET .../documents` + versions | `LiteApi` | upload via existing document workflow |

## 4. Security and permission test report

- Persona catalog denies Trade Bills for Design + Site Engineer.
- Trade bill screen short-circuits before API for restricted personas.
- `FORBIDDEN_FINANCIAL_ACCESS` maps to dedicated failure type + safe UI copy.
- AI routes from Lite personas are blocked client-side; backend `AI_DISABLED_ON_PLAN` mapped.
- Upload checksum logs truncated (no full SHA / tokens).
- Logout clears Lite outbox + caches.
- No `service_role` keys stored (existing guards retained).

## 5. Offline synchronization test report

| Capability | Behavior |
|------------|----------|
| Cache Zones/sites | On Lite shell boot |
| Cache drawings | After successful online load |
| Headcount/cement drafts | SharedPreferences drafts + outbox |
| Photo queue | App documents file + outbox (`clientEventId`) |
| Sync states | pending / syncing / completed / failed / conflict |
| Conflict rule | Skip overwrite when server `updated_at` is newer |
| Auth on sync | Replays authorized APIs only; 401/403 mark failed |

Unit coverage: outbox encode/decode + finance/AI failure mapping.

## 6. Android / iOS build status

- Analyzer (Prompt 3 paths): **No issues found**
- Unit tests: **passed** (`lite_role_catalog_test`, `lite_prompt3_security_offline_test`)
- Android debug APK: **blocked on this machine** — Gradle failed with `java.io.IOException: There is not enough space on the disk` while downloading the wrapper distribution. Free disk space, then re-run `flutter build apk --debug`.
- iOS: camera/location Info.plist keys added; full Xcode archive not run on this Windows host

## 7. Changed Flutter files (Prompt 3 focus)

- `lib/core/offline/lite_offline_models.dart` (new)
- `lib/core/offline/lite_offline_store.dart` (new)
- `lib/core/offline/lite_sync_service.dart` (new)
- `lib/core/lite/lite_plan.dart` (new)
- `lib/core/api/lite_api.dart`
- `lib/core/api/iris_api.dart`
- `lib/core/errors/app_failure.dart`
- `lib/core/services/api_service.dart`
- `lib/core/providers/app_state.dart`
- `lib/features/lite/lite_role_shell.dart`
- `lib/features/lite/screens/lite_headcount_screen.dart`
- `lib/features/lite/screens/lite_cement_screen.dart`
- `lib/features/lite/screens/lite_daily_log_screen.dart`
- `lib/features/lite/screens/lite_drawings_screen.dart`
- `lib/features/lite/screens/lite_weekly_reports_screen.dart`
- `lib/features/lite/screens/lite_trade_bills_screen.dart`
- `lib/features/profile/profile_screen.dart`
- `lib/features/ai_brain/ask_iris_screen.dart`
- `android/app/src/main/AndroidManifest.xml` (camera/location; Prompt 2/3)
- `ios/Runner/Info.plist` (camera/location; Prompt 2/3)
- `pubspec.yaml` (`url_launcher`, `path_provider`)
- `test/lite_prompt3_security_offline_test.dart` (new)
- `docs/PROMPT3_DELIVERABLES.md` (this file)

## 8. Unresolved backend / API limitations

1. Local HireIris checkout may not include production `/lite/*`, `/daily-headcount`, `/cement-register`, `/weekly-reports`, `/trade-bills` routes — mobile clients target production contracts.
2. Weekly report / trade bill **PATCH action** shapes (`action: submit|acknowledge|approve|reject`) follow existing idempotent write patterns; exact enum names must match production. Server 422 messages are surfaced as-is.
3. Full five-role live E2E against production was not completed without providing real credentials in this session.
4. Photo offline queue uses local files (mobile); web Site Engineer remains intentionally blocked.
5. Subscription/payment logic intentionally untouched; Lite plan constants are display/gate helpers only.
