# IRIS Lite Guided Tour — Implementation Report

Date: 2026-05-04  
Scope: Interactive native Flutter guided tour for IRIS Lite (role-aware)

## Feature status

| Feature | Status |
|---|---|
| First-time Welcome Tour | WORKING (welcome dialog + Start / Explore Myself; persisted per user+persona) |
| Dashboard Tour | WORKING (greeting, summary, sites, quick actions, menu, notifications, tabs) |
| Projects Tour | WORKING (role-filtered; Zones/Projects steps) |
| Sites Tour | WORKING |
| Team Tour | WORKING (when module authorized) |
| Daily Operations Tour | WORKING (Daily Logs / Daily Summary / headcount as allowed) |
| Drawings Tour | WORKING |
| Weekly Reports Tour | WORKING (when authorized) |
| Purchase & Storage Tour | WORKING (when authorized; respects Lite restrictions) |
| Trade Bills Tour | WORKING (financial roles only; excluded for Site Engineer / Design when not allowed) |
| Learning Tour | WORKING (includes Civil Site Checks guidance) |
| Calculators Tour | WORKING (when authorized) |
| Notifications Tour | WORKING |
| Profile & Settings Tour | WORKING + Replay entry on Profile / Org Admin Plan screen |
| Role-Based Guidance | WORKING (`GuidedTourCatalog.fullTourFor` + `LiteModuleCatalog`) |
| Contextual Help | WORKING (`ContextualHelpButton` on `LiteScaffold` AppBar + help ids) |
| Progress Persistence | WORKING (`SharedPreferences` `iris_guided_tour_*_v1`; no backend tour API found) |
| Android Mobile Testing | PARTIAL (unit tests pass; interactive overlay not device-lab certified this run) |
| iOS Compatibility Testing | PARTIAL (Flutter UI; no device-lab run this session) |

## Architecture

```
lib/features/lite/guided_tour/
  guided_tour_targets.dart
  guided_tour_models.dart
  guided_tour_prefs.dart
  guided_tour_catalog.dart
  guided_tour_overlay.dart
  guided_tour_controller.dart
  guided_tour_welcome.dart
  guided_tour_scope.dart
  contextual_help_button.dart
```

Highlights **real** widgets via `GlobalKey` + spotlight overlay (no new tour package dependency).

## Wired surfaces

- `lite_role_shell.dart` — tour host, bottom-nav keys, first-login welcome
- `lite_dashboard_base.dart` — home target keys
- `lite_sidebar_drawer.dart` — drawer item keys
- `lite_widgets.dart` — screen header keys + help button
- `profile_screen.dart` / `lite_plan_billing_screen.dart` — Replay Guided Tour

## Tests

`test/guided_tour_test.dart` — catalog role filtering, contextual help, prefs, target ids.

## Not claimed

- Live device farm Android/iOS interaction certification
- Backend tour progress sync (not present in HireIris)
- ERP (non-Lite) shell tour — Lite personas only
