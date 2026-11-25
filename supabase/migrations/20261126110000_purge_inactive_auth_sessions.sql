-- Sign-in sessions: auth.sessions keeps the ones active in the last 13 months.
--
-- Supabase Auth keeps one row per signed-in device in auth.sessions, with the
-- IP address and the user agent of its last refresh, and the refresh tokens of
-- the session in auth.refresh_tokens. A session only goes away on sign-out or
-- account deletion: a phone thrown away or an app uninstalled keeps its row
-- forever. The inactivity timeout of Supabase Auth would end them, but it is
-- not available on the free plan. A pg_cron job deletes, every night, the
-- sessions with no activity for more than 13 months minus one day: the job
-- runs once a day, so a session can live up to one day past the retention,
-- and one day less keeps it under the 13 months of the privacy policy.
--
-- Why 13 months and not 90 days: the app is used by season (Christmas, then a
-- birthday months later). 90 days would sign out many returning users, a
-- burden for those with a pseudo and a password. 13 months still ends the
-- sessions of lost phones and uninstalled apps.
--
-- Effect: a device that has not opened the app for 13 months is signed out (its
-- next token refresh fails and the app shows the sign-in screen). An app in use
-- refreshes its token about every hour, far from the limit.
--
-- Last activity: refreshed_at is set on every token refresh (timestamp without
-- time zone, written in UTC by Supabase Auth), updated_at on every change of the
-- row, created_at at sign-in. Some sessions never refreshed have no
-- refreshed_at; GREATEST ignores NULLs, so the most recent of the three counts.
--
-- auth.refresh_tokens (session_id) and auth.mfa_amr_claims (session_id)
-- reference auth.sessions with ON DELETE CASCADE (checked on dev on
-- 2026-11-25): deleting a session deletes its refresh tokens and MFA claims.
--
-- The table belongs to supabase_auth_admin; postgres has DELETE on it (checked
-- on dev on 2026-11-25 with has_table_privilege). The DO block below fails the
-- migration if it does not, instead of a nightly job failing silently.
-- auth.sessions is created by the Supabase Auth server, not by the Postgres
-- image: the empty databases of scripts/check_supabase_migrations.sh and of the
-- CI replay do not have it, so the check only runs where the table exists
-- (every Supabase project).

-- Deletes the sessions inactive for longer than the retention and returns how
-- many. Internal: run by pg_cron as postgres, so no client can call it. The
-- retention is spelled once, in v_retention, and must stay one day under the
-- 13 months of the privacy policy. plpgsql resolves auth.sessions when it runs,
-- not here, so the function can be created where the table does not exist.
CREATE OR REPLACE FUNCTION public.purge_inactive_auth_sessions()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_retention constant interval := interval '13 months' - interval '1 day';
  v_deleted integer;
BEGIN
  DELETE FROM auth.sessions s
  WHERE GREATEST(s.created_at, s.updated_at, s.refreshed_at AT TIME ZONE 'UTC')
        < now() - v_retention;
  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  RETURN v_deleted;
END;
$$;

REVOKE ALL ON FUNCTION public.purge_inactive_auth_sessions() FROM PUBLIC, anon, authenticated, service_role;

-- The function runs as its owner, the role applying this migration: it must
-- be able to delete from the table (the cascade to refresh_tokens and
-- mfa_amr_claims runs with the privileges of the table owner).
DO $$
BEGIN
  IF to_regclass('auth.sessions') IS NULL THEN
    RAISE NOTICE 'auth.sessions does not exist (database without Supabase Auth): privilege check skipped';
  ELSIF NOT has_table_privilege(current_user, 'auth.sessions', 'DELETE') THEN
    RAISE EXCEPTION '% has no DELETE on auth.sessions: the purge job would fail every night', current_user;
  END IF;
END $$;

-- Every night at 03:53 UTC, after purge-auth-audit-log (03:41). Scheduling by
-- name replaces an existing job (as for purge-user-card-states), so this stays
-- idempotent.
-- No grant on the cron schema: Supabase's after-create hook of the extension
-- already gives postgres USAGE on it.
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;

SELECT cron.schedule(
  'purge-inactive-auth-sessions',
  '53 3 * * *',
  $cron$SELECT public.purge_inactive_auth_sessions()$cron$
);

-- Tests: supabase-tests/auth_sessions_purge.sql.
--
-- Verification:
--   SELECT jobname, schedule, username FROM cron.job
--   WHERE jobname = 'purge-inactive-auth-sessions'; -- one row, 53 3 * * *, postgres
--   SELECT count(*) FROM auth.sessions
--   WHERE GREATEST(created_at, updated_at, refreshed_at AT TIME ZONE 'UTC')
--         < now() - interval '13 months'; -- 0 after the first night
