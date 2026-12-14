# 01 — Architecture Overview

> **Workspace Scope Note:** Only the Flutter client repository (`fudho_app`) is present in this workspace. The Next.js backend (`https://hire-iris-ai.vercel.app`) is deployed externally and inspected via live HTTP probes and the Flutter client's API contracts.

## System Architecture

IRIS (Intelligent Construction Management ERP) uses a unified backend gateway hosted on Vercel (`https://hire-iris-ai.vercel.app/api/v1`) backed by Supabase (Auth, PostgreSQL with Row-Level Security, and Object Storage) and OpenAI for server-side AI features (`POST /api/v1/ai/query`).

```mermaid
flowchart TD
    FlutterMobile["Flutter Mobile (Android / iOS)"] --> ApiClient["ApiClient (Dio + AuthInterceptor)"]
    FlutterWeb["Flutter Web Debug Proxy (127.0.0.1)"] --> WebProxy["web_dev_config.yaml (/api/* proxy)"]
    WebProxy --> NextApi["Next.js API Gateway (hire-iris-ai.vercel.app/api/v1)"]
    ApiClient --> NextApi
    NextWeb["IRIS Next.js Web App"] --> NextApi

    NextApi --> SupabaseAuth["Supabase Auth (JWT & Session)"]
    NextApi --> SupabaseDB["Supabase PostgreSQL (RLS + Org RBAC)"]
    NextApi --> SupabaseStorage["Supabase Storage (Drawings & Artifacts)"]
    NextApi --> OpenAI["OpenAI API (Server-side OPENAI_API_KEY)"]
```

## Mobile Client Layers (`fudho_app`)
- **Configuration:**
  - `lib/config/api_config.dart` (`ApiConfig.baseUrl = 'https://hire-iris-ai.vercel.app'`, Supabase URL & publishable key; no `service_role` or `OPENAI_API_KEY`).
  - `lib/app/config/app_config.dart` (`AppConfig.effectiveApiBaseUrl` uses `Uri.base.origin` only for `kIsWeb` on `localhost`/`127.0.0.1`, and `ApiConfig.baseUrl` on native mobile/production).
- **HTTP & Auth Client:**
  - `lib/core/api/api_client.dart` (`Dio` with JSON content type, `Authorization: Bearer` injection, single-flight token refresh on `401`).
  - `lib/core/api/iris_api.dart` (rate-limit spacing, `/api/v1` root prefix, `{data}` unwrapping, `{error}` -> `AppFailure` mapping).
  - `lib/core/api/backend_api.dart` (auth endpoints: login, register, forgot/reset password, `/auth/me`).
- **Domain Service & State:**
  - `lib/core/services/api_service.dart` (module reads, mutations, multipart drawing uploads, AI queries).
  - `lib/core/providers/app_state.dart` (`ChangeNotifier` holding `Zones`, `sites`, `workers`, `wagePayables`, `claims`, `vendors`, `procurements`, `aiMessages`, RBAC `hasPermission`).
