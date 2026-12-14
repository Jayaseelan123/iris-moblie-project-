# 07 — Root Cause Analysis

## Issues Identified During Investigation

1. **AI Query `400 Bad Request` & Duplicate Console Errors (`POST /api/v1/ai/query`)**
   - **Root Cause A (Client Context Mismatch):** `AppState.sendAiMessage` and `showModuleAiSheet` previously selected `Zones.first.id` and `sites.first.id` independently, sending a `siteId` that could belong to a different Zone than `ZoneId`.
   - **Root Cause B (Duplicate Retry on Upstream `401`):** The Next.js backend wraps OpenAI `401` errors inside HTTP `400` (`AI Provider Auth Error (401): Invalid or unauthorized OPENAI_API_KEY`). Flutter's `400` fallback retried the request a second time until `!AppFailure.isUpstreamAiAuthFailure(f)` was added.
   - **Root Cause C (Server-side `OPENAI_API_KEY`):** Live `/api/v1/ai/query` fails on the Vercel Next.js backend (`hire-iris-ai.vercel.app`) due to an invalid/unauthorized server-side `OPENAI_API_KEY` (or conflicting `OPENAI_ORG_ID` / `OPENAI_Zone_ID`). This must be updated in Vercel by an administrator.

2. **Workforce — Worker Trade Roster Missing in Mobile**
   - **Root Cause:** `WorkforceScreen` only rendered the `Wage Payables` tab (`TabController(length: 1)`) and lacked the `Worker Trade Roster` tab, roster filters, details sheet, and `PATCH /organizations/{id}/workers/{workerId}` edit flow.

3. **Legal Pages & Registration Consent Links**
   - **Root Cause:** `RegisterScreen` displayed underlined `Terms of Service` and `Privacy Policy` text spans without `TapGestureRecognizer`s, and native Flutter `TermsConditionsScreen` / `PrivacyPolicyScreen` did not exist.

4. **Flutter Web Viewport Warning (`dom.dart:188`)**
   - **Root Cause:** `web/index.html` contained a static `<meta name="viewport">` tag that Flutter Web replaces on startup.
