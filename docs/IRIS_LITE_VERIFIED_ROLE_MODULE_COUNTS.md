# IRIS Lite — Verified Role-Wise Module Counts

## Report A — Verified Role-Wise Module Counts

| Role | Web Total Modules (`Navbar` max) | Web Role-Accessible (Base / w/ Adv. Finance) | Web Lite-Eligible (`module_finance=false`) | Flutter Total (`LiteModule`) | Flutter Role-Accessible | Web Screens (`page.tsx`) | Flutter Screens (Targets + Nested) | Verified Status |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| **Organisation Admin** (`organization_owner`, `organization_admin`) | **11** | **7** base / **11** w/ adv. finance | **7** (+`/plan`, `/billing`) | **22** | **18** (`lite_modules.dart:105-125`) | **28** tenant routes | **18** + **8** nested | **SOURCE VERIFIED** *(Live `BLOCKED`)* |
| **Design Team** (`architect_design_engineer`) | **11** | **6** (`Dashboard`, `Operations`, `Projects`, `Sites`, `Approvals`, `Team`) | **6** | **22** | **12** (`lite_modules.dart:126-140`) | **11** routes | **12** + **2** nested | **SOURCE VERIFIED** *(Live `BLOCKED`)* |
| **Project Manager** (`project_manager`, `main_engineer_project_manager`) | **11** | **6** base / **9** w/ adv. finance | **6** | **22** | **14** default / **18** w/ `finance*` (`L141-161, 249-262`) | **14** routes | **14–18** + **6** nested | **SOURCE VERIFIED** *(Live `BLOCKED`)* |
| **Accounts Manager** (`finance_manager`) | **11** | **5** base / **9** w/ adv. finance | **5** | **22** | **10** (`lite_modules.dart:162-174`) | **12** routes | **10** + **3** nested | **SOURCE VERIFIED** *(Live `BLOCKED`)* |
| **Site Engineer** (`civil_site_engineer`) | **11** | **0** (`WEB_ACCESS_BLOCKED` -> `/mobile-only`) | **0** on Web | **22** | **16** mobile-only (`L175-193`) | **1** (`/mobile-only`) | **16** + **3** nested | **SOURCE VERIFIED** *(Live `BLOCKED`)* |

**Web Evidence:** `apps/web/components/Navbar.tsx:199-235`, `apps/web/lib/auth/project-permissions.ts:29-270`, `apps/web/lib/auth/platform-access.ts:8-56`.  
**Flutter Evidence:** `lib/features/lite/lite_modules.dart:7-30, 103-195, 249-262`, `lib/features/lite/lite_navigator.dart:41-98`.
