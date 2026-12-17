# IRIS Lite — Role-Wise Module Counts

**Source Evidence:** `lib/features/lite/lite_modules.dart`, `lib/features/lite/lite_navigator.dart`  
**Web Source Status:** `HireIris-AI` Next.js repository not present in workspace (`UNVERIFIED` / `BLOCKED`).

## Report A — Role-Wise Module Count

| Role | Web Modules | Flutter Modules | Web Submodules | Flutter Submodules | Web Screens | Flutter Screens |
|---|---:|---:|---:|---:|---:|---:|
| Organisation Admin | `UNVERIFIED` (Web repo absent) | 18 | `UNVERIFIED` | 8 nested workflows | `UNVERIFIED` | 18 module targets + 8 nested screens |
| Design Team | `UNVERIFIED` (Web repo absent) | 12 | `UNVERIFIED` | 2 nested (`DrawingViewer`, `ManualCheck`) | `UNVERIFIED` | 12 module targets + 2 nested screens |
| Project Manager | `UNVERIFIED` (Web repo absent) | 14 default (18 if `finance*` granted) | `UNVERIFIED` | 6 nested (`DrawingViewer`, `SitePhotoVerification`, `Headcount`, `Cement`, `ManualCheck`, `TradeBill` if granted) | `UNVERIFIED` | 14–18 module targets + 6 nested |
| Accounts Manager | `UNVERIFIED` (Web repo absent) | 10 | `UNVERIFIED` | 3 nested (`NewTradeBillWithEvidence`, `SiteApprovalDetail`, `ManualCheck`) | `UNVERIFIED` | 10 module targets + 3 nested |
| Site Engineer | `UNVERIFIED` (Web repo absent) | 16 | `UNVERIFIED` | 3 nested (`SitePhotoVerification`, `DrawingViewer`, `ManualCheck`) | `UNVERIFIED` | 16 module targets + 3 nested |

> Note: Top-level `LiteModule` counts are strictly separated from nested submodule/detail screen counts.
