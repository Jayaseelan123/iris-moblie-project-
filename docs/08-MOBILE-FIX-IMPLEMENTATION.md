# 08 — Mobile Fix Implementation

## Files Modified / Created in `fudho_app`

1. **AI Query Integration & UI**
   - `lib/core/services/api_service.dart`: Normalized `module` to lowercase snake_case in `queryIrisAi`; added single `400` fallback retry (`{message, ZoneId}`) for optional `siteId`/`module` mismatches while skipping retry when `AppFailure.isUpstreamAiAuthFailure(f)` is true.
   - `lib/core/providers/app_state.dart`: Scoped `siteId` to `ZoneId` in `sendAiMessage`; added `isAiLoading`, `lastAiErrorPrompt`, and `clearAiMessages()`.
   - `lib/shared/components/module_ai_sheet.dart`: Scoped `effectiveSiteId` to `effectiveZoneId`.
   - `lib/features/ai_brain/ask_iris_screen.dart`: Added empty-query validation, loading state, duplicate-submission prevention, `"Retry last query"` button, and clear-conversation wiring.
   - `test/ai_query_400_retry_test.dart`: Added unit & widget tests for normalization, `400` retry, no-retry on wrapped `401`, and empty input validation.

2. **Workforce — Worker Trade Roster**
   - `lib/core/models/models.dart`: Extended `WorkerOption` with backend roster fields (`category`, `paymentBasis`, `status`, `ZoneId`, `ZoneName`, `siteId`, `siteName`, `phone`, emergency contact fields).
   - `lib/core/services/api_service.dart`: Added `updateWorker(...)` (`PATCH /organizations/{orgId}/workers/{workerId}`).
   - `lib/core/providers/app_state.dart`: Cached `workers` in `AppState.fetchWorkers()` and added optional `workers` parameter to `seedForTest(...)`.
   - `lib/features/workforce/workforce_screen.dart`: Added `Worker Trade Roster` tab, search/status/trade/Zone filters, responsive desktop table & mobile cards, Worker Details bottom sheet, and Edit Worker modal gated by `AppPermission.labourWorkerManage`.
   - `test/workforce_trade_roster_test.dart`: Added unit & widget tests.

3. **Legal Pages & Consent**
   - `lib/features/legal/legal_documents.dart`: Complete 30-section Terms & Conditions and 26-section Privacy Policy.
   - `lib/features/legal/legal_document_screen.dart`: Native `TermsConditionsScreen` and `PrivacyPolicyScreen`.
   - `lib/features/auth/register_screen.dart`, `lib/features/auth/login_screen.dart`, `lib/features/profile/profile_screen.dart`: Wired clickable links to both legal screens.
   - `test/legal_documents_test.dart`: Added unit & widget tests.

4. **Flutter Web Viewport**
   - `web/index.html`: Removed the duplicate static `<meta name="viewport">` tag.
