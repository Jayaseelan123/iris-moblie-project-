# 04 — Authentication & Authorization Flow

## Authentication Architecture
IRIS uses **Supabase Auth** for user identity and JWT issuance, paired with `ApiClient` (`lib/core/api/api_client.dart`) and `BackendApi` (`lib/core/api/backend_api.dart`) for organization membership and RBAC enforcement.

```mermaid
sequenceDiagram
    participant User
    participant App as Flutter App
    participant Supa as Supabase Auth
    participant API as Next.js API (/api/v1)

    User->>App: Sign In / Register
    App->>API: POST /api/v1/auth/login or /register
    API->>Supa: Verify credentials / create user
    Supa-->>API: access_token + refresh_token
    API-->>App: Session tokens + user + organization
    App->>App: Store tokens in SecureTokenStorage

    App->>API: GET/POST /api/v1/... (Authorization: Bearer token)
    alt Token Expired (401)
        App->>Supa: Single-flight refreshSession(refreshToken)
        Supa-->>App: New access_token
        App->>API: Retry original request with new token
    else Upstream AI Auth 401
        API-->>App: 400/401 AI_PROVIDER_UNAUTHORIZED
        App-->>User: Show AI unavailable (preserve IRIS session)
    end
```

## Key Safeguards Verified
- **No `service_role` in Flutter:** Checked `lib/` and `web/`; `supabase_client_provider.dart` explicitly throws `StateError` if a `service_role` or `sb_secret_` key is passed.
- **Session Preservation on AI Auth Failure:** Verified in `test/iris_ai_auth_failure_test.dart` that an upstream OpenAI `401` from `/api/v1/ai/query` never clears `SecureTokenStorage` or revokes the user's IRIS session.
- **RBAC Enforcement:** UI actions (such as Worker Trade Roster registration/editing via `AppPermission.labourWorkerManage`) respect `state.hasPermission(...)`, matching backend role enforcement.
