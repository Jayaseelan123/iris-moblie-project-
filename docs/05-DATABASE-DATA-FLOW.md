# 05 — Database & Data Flow

## Data Synchronization Model
All business records flow through the Next.js API gateway (`/api/v1`) and Supabase PostgreSQL with Row-Level Security (RLS) scoped by `organizationId`, `ZoneId`, and `siteId`. Flutter stores no duplicate local database.

```mermaid
flowchart LR
    UI["Flutter Screens (Workforce, Claims, Zones, Finance)"] --> State["AppState (ChangeNotifier)"]
    State --> Service["ApiService (lib/core/services/api_service.dart)"]
    Service --> IrisApi["IrisApi (Rate-limit & Envelope Unwrapping)"]
    IrisApi --> Client["ApiClient (Dio + Bearer JWT)"]
    Client --> Backend["Next.js /api/v1 Routes"]
    Backend --> PG["Supabase PostgreSQL (RLS + Org Scoping)"]
    Backend --> Bucket["Supabase Storage (Drawings & Photos)"]
```

## Key Data Consistency Rules
- **Single Source of Truth:** `AppState.fetchLiveData` loads organization-scoped datasets and exposes `DataSource` availability (`OverviewStatusBanner`) so missing/denied sources are never faked as zero.
- **Zone/Site Scoping:** For AI queries (`AppState.sendAiMessage` and `showModuleAiSheet`), `siteId` is strictly selected from sites matching the active `ZoneId`, preventing cross-Zone `(ZoneId, siteId)` mismatches.
- **Worker Trade Roster:** `WorkerOption` parses backend worker fields (`trade`, `category`, `payment_basis`, `daily_rate`/`wage_rate`, `status`/`is_active`, `Zone_id`, `site_id`, `phone`, `emergency_contact_*`) directly from `GET /organizations/{id}/workers`.
