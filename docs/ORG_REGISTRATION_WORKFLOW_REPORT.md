# IRIS Organisation Registration Workflow — Implementation Report

Date: 2026-05-04  
Scope: Flutter (`fudho_app`) + existing HireIris web Super Admin console  
Rule: Reuse existing APIs/statuses; no invented payment or plan catalogs.

## Lifecycle (implemented)

**REGISTER → DETAILS → REVIEW → FEE SUMMARY → SUBMIT → RAZORPAY → SERVER VERIFY → PENDING SUPER ADMIN (24h target) → APPROVED → SUBSCRIPTION → DASHBOARD**

Status mapping to existing backend (not invented enums):

| Prompt stage | Existing backend |
|---|---|
| Registration submitted / awaiting fee | `registration_payments.status = PENDING` |
| Payment failed / cancelled | `FAILED` / `CANCELLED` |
| Payment verified | `SUCCESS` (+ server signature verify) |
| Admin review pending | `organizations.status = pending_approval` → API `ORGANIZATION_PENDING_APPROVAL` |
| Approved | `organizations.status = active` + plan via `signup-decision` |
| Rejected | `organizations.status = rejected` → API `ORGANIZATION_REJECTED` |

`PAYMENT_VERIFIED_PENDING_APPROVAL` is represented by payment `SUCCESS` + org `pending_approval` after first gated sign-in / provision. No duplicate status system was added.

## Feature status

| Feature | Status |
|---|---|
| Organisation Registration | WORKING (wired to `POST /api/v1/auth/register`) |
| Registration Validation | WORKING (client + server fields only) |
| Plan Selection | PARTIAL — registration fee ₹500 from backend constant; **subscription plan chosen by Super Admin on approve** (existing `signup-decision` + `planId`). No public Flutter plan catalog API for self-serve. |
| Payment Gateway | WORKING (existing Razorpay + order/verify/status routes) |
| Backend Payment Verification | WORKING (server signature; client never marks success alone) |
| Approval Pending Screen | WORKING (`RegistrationStatusScreen`) |
| Super Admin Review | WORKING on **web** `/platform` signups tab (approve/reject + plan). Not duplicated in Flutter. |
| 24-Hour Approval Tracking | PARTIAL — SLA remaining/overdue from **server** `createdAt` / `paidAt` on Flutter status + web console. **No backend overdue email/job found** — overdue stays pending, never auto-approved. |
| Approve / Reject Workflow | WORKING (existing `POST .../signup-decision`) |
| Email / Notifications | PARTIAL — approval/rejection emails exist in `decideSignup`. Registration/payment/overdue push emails not re-verified end-to-end in this pass. |
| Subscription Activation | WORKING on approve path (`startSubscriptionOnApproval`) |
| Dashboard Access After Approval | WORKING — AuthGate + login block until active membership |
| Unauthorized Access Prevention | WORKING — unapproved / unpaid / rejected cannot open ERP child |

## Flutter changes

- Multi-step `register_screen.dart` (details → review → fee → submit)
- `registration_status_screen.dart` (payment verified / pending / rejected timeline + 24h remaining)
- `auth_gate.dart` gates payment **and** Super Admin approval
- Login routes `ORGANIZATION_PENDING_APPROVAL` / `ORGANIZATION_REJECTED` to status screens; keeps session for those codes
- Payment success → status screen (not dashboard)
- Router: `/registration-status`

## Web changes

- Platform console signups table: 24h SLA badge (remaining / approaching / overdue), clearer approval section copy

## Not tested end-to-end in this environment

Live Razorpay capture, duplicate webhook callbacks, production email delivery, and live Super Admin approve against a new paid org require deployed credentials and a real payment. Do **not** treat this report as production payment/approval certification without that evidence.

## Blocked / out of scope

- Inventing organisation-type / state / city as mandatory fields (not on register API)
- Auto-approve after 24 hours (explicitly forbidden; not implemented)
- Flutter Super Admin console (platform APIs are web Super Admin only)
- Overdue admin notification cron (no existing job located)
