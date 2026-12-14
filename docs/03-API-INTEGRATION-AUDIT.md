# 03 — API Integration Audit

## Live Endpoint Probes (`https://hire-iris-ai.vercel.app/api/v1`)
Probed unauthenticated to confirm route deployment and authentication enforcement:

| Method | Endpoint | Live HTTP Status | Meaning |
|---|---|---|---|
| `GET` | `/health` | `200` | Healthy (`database`, `storage`, `environment` all `healthy`) |
| `GET` | `/auth/me` | `401` | Deployed & auth-guarded |
| `GET` | `/Zones` | `401` | Deployed & auth-guarded |
| `GET` | `/sites` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/members` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/invitations` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/workers` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/workers/{workerId}` | `401` | Deployed & auth-guarded |
| `PATCH` | `/organizations/{id}/workers/{workerId}` | `401` | Deployed & auth-guarded |
| `DELETE` | `/organizations/{id}/workers/{workerId}` | `405` | Method not allowed (archival/deactivation via `PATCH` status) |
| `GET` | `/organizations/{id}/vendors` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/purchase-orders` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/wage-payables` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/subcontractor-claims` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/subcontractor-invoices` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/supplier-bills` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/petty-cash` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/payments` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/client-invoices` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/audit-logs` | `401` | Deployed & auth-guarded |
| `GET` | `/organizations/{id}/materials` | `404` | Not at org-path on Next.js (handled cleanly in `ApiService`) |
| `POST` | `/ai/query` | `401` (with JSON) / `400` (no body) | Deployed; requires auth + valid server `OPENAI_API_KEY` |

## Client Architecture Summary
- **Base URL:** `AppConfig.effectiveApiBaseUrl` returns `Uri.base.origin` on `kIsWeb` localhost (proxied via `web_dev_config.yaml` to `https://hire-iris-ai.vercel.app`) and `ApiConfig.baseUrl` (`https://hire-iris-ai.vercel.app`) on Android, iOS, and production builds.
- **Error Mapping:** `AppFailure.fromDioException` + `ApiService.mapAiQueryError` map `400`, `401`, `403`, `404`, `409`, `422`, `429`, `5xx`, and network/timeout errors to user-safe messages without exposing tokens or API keys.
