-- Migration: confirm no SaaS Membership / plan / subscription tables to drop
-- Date: 2026-03-30
-- Scope: IRIS Flutter client inventory + shared Postgres schema expectations
--
-- VERIFY (Flutter workspace): there is no Membership plan/subscription product
-- in this app. Do NOT drop organization membership tables — they power org
-- access, roles, and site team permissions.
--
-- SAFE / KEEP (do not drop):
--   organization_members
--   organization_invitations (if present)
--   users / app_users profiles
--   role / permission tables used by RBAC
--
-- This migration is intentionally a no-op on the product schema. It records
-- the decision and can be applied safely on a copy first, then production.
--
-- Reversible: yes (no schema changes).

DO $$
BEGIN
  RAISE NOTICE 'No SaaS Membership/plan tables removed. organization_members KEPT.';
END $$;
