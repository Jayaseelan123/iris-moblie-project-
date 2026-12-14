# 02 — Web-to-Mobile Module Comparison

> **Reference Basis:** Observed Flutter client implementations (`lib/features/*`, `lib/core/services/api_service.dart`) and live endpoint probes against `https://hire-iris-ai.vercel.app/api/v1`. Next.js web source files are outside this workspace.

| # | Module | Web Reference Status | Mobile Implementation (`fudho_app`) | Primary Backend Endpoint(s) |
|---|---|---|---|---|
| 1 | Login & Auth | Live (`/api/v1/auth/login`, `/me`) | `LoginScreen` + `BackendApi` + `ApiClient` | `POST /api/v1/auth/login`, `GET /api/v1/auth/me` |
| 2 | Registration & Email Verification | Live (`/api/v1/auth/register`) | `RegisterScreen` with required consent checkbox + `termsAccepted` | `POST /api/v1/auth/register`, `POST /api/v1/auth/resend-confirmation` |
| 3 | Organization Management | Live (`/api/v1/organizations/{id}`) | `AppState` + `SelectOrganizationScreen` | `GET /api/v1/organizations/{id}` |
| 4 | Dashboard | Live (`/api/v1/health`, `/Zones`, `/sites`) | `DashboardScreen` + `OverviewStatusBanner` | `GET /api/v1/Zones`, `GET /api/v1/sites` |
| 5 | Team Management | Live (`/members`, `/invitations`) | `UsersScreen` (`fetchLiveMembers`, `fetchLiveInvitations`, invite/resend/revoke) | `GET/POST /organizations/{id}/members`, `/invitations` |
| 6 | Workforce & Trade Roster | Live (`/workers`, `/wage-payables`) | `WorkforceScreen` (Wage Payables + newly added Worker Trade Roster tab & Edit modal) | `GET/POST /organizations/{id}/workers`, `PATCH .../workers/{id}`, `GET .../wage-payables` |
| 7 | Zones & Sites | Live (`/Zones`, `/sites`) | `ZonesScreen`, `ZoneDetailsScreen`, `SitesScreen` | `GET/POST/PATCH/DELETE /Zones`, `/sites` |
| 8 | Site Diary & Operations | Live (`/sites/{id}/...`) | `OperationsScreen`, `SiteUpdateScreen` | `GET /sites/{id}/expenses`, `/progress`, `/issues`, `/rfis` |
| 9 | Drawings & Documents | Live (`/Zones/{id}/documents`) | `ZoneDetailsScreen` (Drawings tab + upload + revision + download) | `GET/POST /Zones/{id}/documents` |
| 10 | AI Drawing Verification | Live (`POST /api/v1/ai/query`) | `verifyDrawingDocumentWithAi` + `_showDrawingAiReviewDialog` | `POST /api/v1/ai/query` (`module: 'documents'`) |
| 11 | Procurement & Vendors | Live (`/vendors`, `/purchase-orders`) | `ProcurementScreen` (Register Vendor & Create PO) | `GET/POST /organizations/{id}/vendors`, `/purchase-orders` |
| 12 | Finance & Payments | Live (`/client-invoices`, `/payments`, etc.) | `FinanceScreen` | `GET /organizations/{id}/client-invoices`, `/supplier-bills`, `/petty-cash`, `/payments` |
| 13 | Subcontractor Claims | Live (`/subcontractor-claims`) | `ClaimsScreen` (Create Subcontractor Valuation Claim) | `GET /organizations/{id}/subcontractor-claims`, `/subcontractor-invoices` |
| 14 | Attendance | Live (`/sites/{id}/attendance`) | `AttendanceRecord` via `fetchLiveAttendance` | `GET /sites/{id}/attendance` |
| 15 | Safety & QA/QC | Live (`/sites/{id}/inspections`, `/issues`) | `OperationsScreen` / `ZoneDetailsScreen` | `GET /sites/{id}/inspections`, `/issues` |
| 16 | Audit Logs | Live (`/audit-logs`) | `AuditLogsScreen` | `GET /organizations/{id}/audit-logs` |
| 17 | Profile & Settings | Live | `ProfileScreen` (info sheets, change password, legal links, sign out) | `GET /api/v1/auth/me` |
| 18 | Terms & Conditions | Live (`/terms` → `200`) | `TermsConditionsScreen` (30 sections, native Flutter) | Native shared `legal_documents.dart` |
| 19 | Privacy Policy | Live (`/privacy` → `200`) | `PrivacyPolicyScreen` (26 sections, native Flutter) | Native shared `legal_documents.dart` |
| 20 | Ask IRIS AI Assistant | Live (`POST /api/v1/ai/query`) | `AskIrisScreen` + `IrisModuleAiAction` (`showModuleAiSheet`) | `POST /api/v1/ai/query` |
