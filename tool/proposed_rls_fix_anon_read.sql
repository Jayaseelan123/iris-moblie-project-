-- PROPOSED FIX - NOT APPLIED. Review with whoever owns the database first.
--
-- Finding (2026-11-25): with only the public (publishable) key and no login,
-- the REST API returned rows from public.Zones (57) and public.sites (4).
--
-- Before running: confirm the web application has no public, signed-out page
-- that reads these tables. Run in a staging Zone first if one exists.

-- STEP 1. Inspect current state (read-only).
select schemaname, tablename, rowsecurity
from pg_tables
where schemaname = 'public'
order by tablename;

select tablename, policyname, roles, cmd, qual, with_check
from pg_policies
where schemaname = 'public'
order by tablename, policyname;

select table_name, grantee, privilege_type
from information_schema.role_table_grants
where table_schema = 'public' and grantee = 'anon'
order by table_name, privilege_type;

-- STEP 2. Remove signed-out access to the two exposed tables.
begin;
revoke all on table public.Zones from anon;
revoke all on table public.sites from anon;
alter table public.Zones enable row level security;
alter table public.sites enable row level security;
commit;

-- Enabling RLS on a table with no policy for signed-in users hides every row
-- from them. Check the pg_policies output from step 1 before committing.

-- STEP 3. Close any permissive policy.
-- In the step 1 output, look for policies on Zones / sites whose roles
-- include "public" or "anon", or whose qual is simply "true". A "true" policy
-- also lets one organization's signed-in users read another's rows.
-- Replace it with a membership check, for example:
--
--   create policy Zones_member_select on public.Zones
--     for select to authenticated
--     using (exists (
--       select 1 from public.organization_members m
--       where m.organization_id = Zones.organization_id
--         and m.user_id = auth.uid()
--         and m.status = 'active'));
--
-- Check that organization_members.user_id really equals auth.uid() and that
-- 'active' is the right status value before using it.

-- STEP 4. Verify from outside the database: an unauthenticated
--   HEAD /rest/v1/Zones?select=id  (Prefer: count=exact)
-- should now be refused. Then confirm signed-in users of two different
-- organizations each see only their own Zones.
