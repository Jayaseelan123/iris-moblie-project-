# Membership product removal — 2026-03-30

## Outcome

No SaaS **Membership / plan / subscription / premium** feature existed in
`fudho_app`. Organization membership (`OrgMembership`, `MembershipResolver`,
invite/roster/RBAC) was **kept** as required for authentication, roles, and
site team access.

## What we did instead

1. Inventoried all `membership` / `plan` / `premium` / `subscription` hits.
2. Backed up org-membership related sources under
   `backups/remove-membership-2026-03-30/`.
3. Added GoRouter redirects from legacy Membership URLs
   (`/membership`, `/pricing`, `/subscribe`, `/premium`, `/plans`, …) →
   `/dashboard`.
4. Softened user-facing copy from “organization membership” →
   “organization access” (logic unchanged).
5. Added no-op SQL migration documenting that `organization_members` must stay.

## Git branch

Git was **not available** in this environment (no `.git`, `git.exe` not on
PATH). Backup folder used instead of `remove-membership` branch.

## Backend / payments

Next.js backend lives outside this repo (`hire-iris-ai.vercel.app`). No
Membership payment gateway or renewal jobs are present in the Flutter client.
