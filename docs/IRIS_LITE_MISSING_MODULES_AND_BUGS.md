# IRIS Lite — Missing Modules & Bugs Register

## Confirmed Bugs
| Issue ID | Role | Module | Screen | Expected Behavior | Actual Behavior | Evidence | Severity | Recommended Fix |
|---|---|---|---|---|---|---|---|---|
| **BUG-001** | All | RBAC / Sidebar Tests | Test Suite | `lite_sidebar_permission_test.dart` & `rbac_permissions_test.dart` compile and pass. | Compilation fails on stale `Zone*` symbol names (`AppPermission.ZoneView`, `LitePersona.ZoneManager`, `lookup.memberships.single.ZoneRoles`). | `task-24311` test output. | Medium | Update both test files to current symbol names (`projectView`, `projectManager`, etc.). |

## Blocked / Unverified Gaps
- **Web Source (`HireIris-AI`):** Not present in workspace (`BLOCKED` for live Web-to-Flutter comparison).
- **Live Credentials & Backend DB:** Unavailable (`BLOCKED` for live `/auth/me`, CRUD persistence, Supabase RLS/Storage, and `WEB_ACCESS_BLOCKED` server verification).
- **Physical Android/iOS Devices:** None connected (`BLOCKED` for native mobile screenshot capture).
