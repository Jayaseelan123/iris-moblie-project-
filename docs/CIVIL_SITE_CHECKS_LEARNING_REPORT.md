# Civil Site Checks Learning — Implementation Report

Date: 2026-05-04  
Module: IRIS Lite Learning → **Civil Site Checks**

## Content status

| Content | Status |
|---|---|
| 01. Site Preparation & Layout | WORKING |
| 02. Excavation & Foundation | WORKING |
| 03. Reinforcement, Formwork & Concrete | WORKING |
| 04. Brickwork, Blockwork & Plastering | WORKING |
| 05. Waterproofing, Finishing & Final Quality | WORKING |

## Feature status

| Feature | Status |
|---|---|
| Category in Learning (chip + 5 cards) | WORKING |
| Exactly 5 contents | WORKING |
| 11-section structured lesson | WORKING |
| Educational checklist (reviewed, not site approval) | WORKING |
| Knowledge assessment + score/retry | WORKING |
| Progress persistence | WORKING (SharedPreferences `iris_civil_site_checks_progress_v1`) |
| Backend learning progress API | NOT AVAILABLE — reused existing on-device Learning persistence pattern; no HireIris `/lite/learning` progress endpoints found |
| Existing Learning categories unaffected | WORKING |
| Analyze | No issues on new files |
| Widget/unit tests | WORKING (`test/civil_site_checks_learning_test.dart` — 4/4 passed) |

## Files added/updated

- `lib/features/lite/learning/civil_site_checks_data.dart`
- `lib/features/lite/learning/civil_site_checks_screens.dart`
- `lib/features/lite/learning/civil_site_checks_progress.dart`
- `lib/features/lite/screens/lite_learning_screen.dart` (Civil Site Checks entry)
- `test/civil_site_checks_learning_test.dart`

## Notes

- Checklists are **educational** only; they do not create project inspection records.
- Numerical tolerances are deferred to approved drawings / project specs / adopted IS codes — no invented universal limits.
- No AI / Lite credit usage added.
