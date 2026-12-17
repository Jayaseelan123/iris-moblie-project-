# IRIS Lite — Role Module Counts Verified

## Report A — Verified Role-Wise Module Counts

| Role | Web Total Modules | Web Role-Accessible | Web Lite-Eligible | Flutter Total | Flutter Role-Accessible | Web Screens | Flutter Screens | Status |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| **Organisation Admin** | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | **22** enum | **18** (`L105-125`) | `UNVERIFIED` | **18** targets + **8** nested | **`PARTIAL`** *(Web `BLOCKED`)* |
| **Design Team** | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | **22** enum | **12** (`L126-140`) | `UNVERIFIED` | **12** targets + **2** nested | **`PARTIAL`** *(Web `BLOCKED`)* |
| **Project Manager** | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | **22** enum | **14** default / **18** w/ `finance*` (`L141-161, 249-262`) | `UNVERIFIED` | **14–18** targets + **6** nested | **`PARTIAL`** *(Web `BLOCKED`)* |
| **Accounts Manager** | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | **22** enum | **10** (`L162-174`) | `UNVERIFIED` | **10** targets + **3** nested | **`PARTIAL`** *(Web `BLOCKED`)* |
| **Site Engineer** | `UNVERIFIED` | `UNVERIFIED` | `UNVERIFIED` | **22** enum | **16** (`L175-193`) | `UNVERIFIED` | **16** targets + **3** nested | **`PARTIAL`** *(Web `BLOCKED`)* |

**Flutter Source Evidence:** `lib/features/lite/lite_modules.dart` (`LiteModule` lines 7–30; `modulesFor` lines 103–195; `authorizedModules` lines 249–262), `lib/features/lite/lite_navigator.dart` (lines 41–98).
