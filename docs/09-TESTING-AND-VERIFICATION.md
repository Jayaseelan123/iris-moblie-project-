# 09 — Testing and Verification

## Executed Checks & Observed Results

| Check / Command | Scope | Result | Notes |
|---|---|---|---|
| `flutter analyze lib` | Entire `lib/` source | **0 errors** | 6 pre-existing `info` hints, 1 pre-existing `warning` in `site_update_screen.dart`. |
| `flutter test test/api_integration_test.dart` | API client reads, writes, RBAC, health, errors | **14/14 PASS** | Mocked HTTP adapter verifying real endpoint paths & payloads. |
| `flutter test test/ai_query_400_retry_test.dart test/iris_ai_auth_failure_test.dart` | AI query retry, `401` session preservation, UI validation | **6/6 PASS** | Verifies module normalization, `400` retry, no-retry on wrapped `401`. |
| `flutter test test/workforce_trade_roster_test.dart test/workforce_register_worker_modal_test.dart test/workforce_wage_payable_modal_test.dart` | Worker Trade Roster, Register Worker, Wage Payable | **5/5 PASS** | Verifies parsing, filters, details/edit, RBAC hiding. |
| `flutter test test/legal_documents_test.dart` | Terms & Conditions, Privacy Policy, Login/Register consent | **4/4 PASS** | Verifies 30 Terms sections, 26 Privacy sections, navigation, checkbox block. |
| `GET https://hire-iris-ai.vercel.app/api/v1/health` | Production backend health | **HTTP 200 PASS** | `database: healthy`, `storage: healthy`, `environment: healthy`. |
| Full `flutter test` (all files at once) | Entire `test/` directory | **Blocked (Disk Full)** | Windows `C:` temp ran out of space (`errno = 112`) during combined compilation. |
| Android & iOS physical/emulator runs | Native device runtime | **Not Executed** | No Android/iOS emulator or device run was executed in this Windows session. |
