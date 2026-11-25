-- Sign-in logs: auth.audit_log_entries keeps 90 days at most.
--
-- Supabase Auth writes one row per account event (sign-up, sign-in, token
-- refresh, password reset...), with the IP address when it has one. Nothing
-- ever deletes them, not even deleting the account (no foreign key to
-- auth.users). The privacy policy (site/confidentialite.html, "Conservation
-- des données") promises 90 days at most: a pg_cron job deletes the rows
-- older than 89 days every night. The job runs once a day, so a row can live
-- up to one day past the retention: 89 days keeps it under 90.
--
-- The table belongs to supabase_auth_admin; postgres has DELETE on it
-- (checked on dev on 2026-11-24 with has_table_privilege). The DO block
-- below fails the migration if it does not, instead of a nightly job failing
-- silently.

-- Deletes the rows older than the retention and returns how many. Internal:
-- run by pg_cron as postgres, so no client can call it. The retention is
-- spelled once, in v_retention, and must stay one day under the 90 days of
-- the privacy policy.
CREATE OR REPLACE FUNCTION public.purge_auth_audit_log()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_retention constant interval := interval '89 days';
  v_deleted integer;
BEGIN
  DELETE FROM auth.audit_log_entries
  WHERE created_at < now() - v_retention;
  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  RETURN v_deleted;
END;
$$;

REVOKE ALL ON FUNCTION public.purge_auth_audit_log() FROM PUBLIC, anon, authenticated, service_role;

-- The function runs as its owner, the role applying this migration: it must
-- be able to delete from the table.
DO $$
BEGIN
  IF NOT has_table_privilege(current_user, 'auth.audit_log_entries', 'DELETE') THEN
    RAISE EXCEPTION '% has no DELETE on auth.audit_log_entries: the purge job would fail every night', current_user;
  END IF;
END $$;

-- Every night at 03:41 UTC. Scheduling by name replaces an existing job (as
-- for purge-user-card-states), so this stays idempotent.
-- No grant on the cron schema: Supabase's after-create hook of the extension
-- already gives postgres USAGE on it.
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;

SELECT cron.schedule(
  'purge-auth-audit-log',
  '41 3 * * *',
  $cron$SELECT public.purge_auth_audit_log()$cron$
);

-- Tests: supabase-tests/auth_audit_log_purge.sql.
--
-- Verification:
--   SELECT jobname, schedule, username FROM cron.job
--   WHERE jobname = 'purge-auth-audit-log'; -- one row, 41 3 * * *, postgres
--   SELECT count(*) FROM auth.audit_log_entries
--   WHERE created_at < now() - interval '90 days'; -- 0 after the first night
