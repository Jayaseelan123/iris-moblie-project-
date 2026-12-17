# IRIS Lite — API & Data Audit

- **Configured Endpoints (`lib/core/constants/api_endpoints.dart`):** `login`, `me`, `register`, `forgotPassword`, `resetPassword`, `resendConfirmation`, `verifyInvitation`, `projects`, `sites`, `users`, `invitations`, `organizations`, `clientInvoices`, `purchaseOrders`, `vendors`, `wagePayables`, `claims`, `auditLogs`, `overview`, `health`.
- **Client Secret Audit:** `Select-String` across `lib/**/*.dart` confirmed `service_role` is **not** present in Flutter client code.
- **Database Migrations Present:** `migrations/20260330_no_saas_membership_product.sql`.
- **Automated Contract Verification:** `AppFailure` (`403 AI_DISABLED_ON_PLAN`, `403 MODULE_DISABLED`), `LiteOfflineStore` (`clientEventId` outbox), and Trade Bills payload validation passed in `lite_prompt3_security_offline_test.dart` & `lite_trade_bills_test.dart`.
- **Live API & Database Persistence:** **`BLOCKED` / `NOT VERIFIED`** (no live role accounts, no backend Drizzle/Supabase RLS source in workspace).
