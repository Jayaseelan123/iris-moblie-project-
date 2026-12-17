# IRIS Lite — Module Missing & Bug Register

## Confirmed Bug (`BUG-001`)
- **Severity:** Medium
- **Role / Module:** All roles / RBAC unit test suite
- **File & Lines (`task-24430`):** `test/rbac_permissions_test.dart`
  - Line `104`: `Error: No named parameter with the name 'ZoneId'` (`RbacContext` at `lib/core/auth/rbac_permissions.dart:108`)
  - Line `112`: `Error: No named parameter with the name 'ZoneId'`
  - Lines `121`, `123`: `Error: Member not found: 'ZoneView'` (`AppPermission.ZoneView`)
  - Line `144`: `Error: The getter 'ZoneRoles' isn't defined for the type 'OrgMembership'` (`lib/core/models/overview_records.dart`)
- **Note on `test/lite_sidebar_permission_test.dart`:** All 6 widget tests inside `lite_sidebar_permission_test.dart` **passed** (`+6` in `task-24430`); the `task-24430` run exited 1 due to `rbac_permissions_test.dart` failing compilation.

## Web vs Flutter Missing Items
- **`UNVERIFIED` / `BLOCKED`:** Cannot classify Web-to-Flutter missing modules without the `HireIris-AI` Next.js repository.
