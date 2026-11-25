-- Purge of the auth sessions inactive for more than 13 months minus one day
-- (20261126110000_purge_inactive_auth_sessions).
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

-- Functions created by postgres have no EXECUTE for PUBLIC by default
-- (20261012110000_restrict_anon_privileges): the helpers below are called
-- after switching role. Rolled back with the rest.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

CREATE FUNCTION pg_temp.expect_true(label text, condition boolean)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF condition IS NOT TRUE THEN
    RAISE EXCEPTION 'FAIL %', label;
  END IF;
  RAISE NOTICE 'ok   %', label;
END $$;

CREATE FUNCTION pg_temp.expect_denied(label text, statement text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE EXCEPTION 'FAIL %: allowed, expected a denial', label;
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'ok   % (denied)', label;
END $$;

-- auth.sessions comes from the Supabase Auth server: on the empty database of
-- the script it is created by supabase-tests/setup/auth_server_tables.sql.

INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-a5e5-0000000000f1');

-- Fixtures: last activity on both sides of the retention (13 months minus one
-- day, the value of the function), carried by
-- each of the three columns in turn. refreshed_at has no time zone and holds
-- UTC, as Supabase Auth writes it.
INSERT INTO auth.sessions (id, user_id, created_at, updated_at, refreshed_at) VALUES
  -- 1. Old everywhere: purged.
  ('00000000-0000-4000-a5e5-000000000001', '00000000-0000-4000-a5e5-0000000000f1',
   now() - interval '500 days', now() - interval '500 days', (now() - interval '500 days') AT TIME ZONE 'UTC'),
  -- 2. Never refreshed, last change just past the retention: purged.
  ('00000000-0000-4000-a5e5-000000000002', '00000000-0000-4000-a5e5-0000000000f1',
   now() - interval '500 days', now() - (interval '13 months' - interval '1 day') - interval '1 hour', NULL),
  -- 3. Never refreshed, last change just inside the retention: kept.
  ('00000000-0000-4000-a5e5-000000000003', '00000000-0000-4000-a5e5-0000000000f1',
   now() - interval '500 days', now() - (interval '13 months' - interval '1 day') + interval '1 hour', NULL),
  -- 4. Old row, refreshed recently: kept (refreshed_at counts).
  ('00000000-0000-4000-a5e5-000000000004', '00000000-0000-4000-a5e5-0000000000f1',
   now() - interval '500 days', now() - interval '500 days', (now() - interval '1 day') AT TIME ZONE 'UTC'),
  -- 5. Refreshed just past the retention: purged.
  ('00000000-0000-4000-a5e5-000000000005', '00000000-0000-4000-a5e5-0000000000f1',
   now() - interval '500 days', now() - interval '500 days', (now() - (interval '13 months' - interval '1 day') - interval '1 hour') AT TIME ZONE 'UTC'),
  -- 6. Signed in today, nothing else: kept.
  ('00000000-0000-4000-a5e5-000000000006', '00000000-0000-4000-a5e5-0000000000f1',
   now(), NULL, NULL);

INSERT INTO auth.refresh_tokens (token, user_id, session_id, created_at, updated_at) VALUES
  ('purge-test-token-1', '00000000-0000-4000-a5e5-0000000000f1', '00000000-0000-4000-a5e5-000000000001',
   now() - interval '500 days', now() - interval '500 days'),
  ('purge-test-token-4', '00000000-0000-4000-a5e5-0000000000f1', '00000000-0000-4000-a5e5-000000000004',
   now() - interval '1 day', now() - interval '1 day');

SELECT pg_temp.expect_true('purge deletes the three sessions inactive for longer than the retention',
  public.purge_inactive_auth_sessions() = 3);
SELECT pg_temp.expect_true('active sessions stay',
  (SELECT array_agg(id ORDER BY id) FROM auth.sessions
   WHERE user_id = '00000000-0000-4000-a5e5-0000000000f1')
  = ARRAY['00000000-0000-4000-a5e5-000000000003', '00000000-0000-4000-a5e5-000000000004',
          '00000000-0000-4000-a5e5-000000000006']::uuid[]);
SELECT pg_temp.expect_true('the refresh tokens of a purged session go with it',
  (SELECT array_agg(token ORDER BY token) FROM auth.refresh_tokens
   WHERE user_id = '00000000-0000-4000-a5e5-0000000000f1')
  = ARRAY['purge-test-token-4']::varchar[]);
SELECT pg_temp.expect_true('the user stays',
  EXISTS (SELECT 1 FROM auth.users WHERE id = '00000000-0000-4000-a5e5-0000000000f1'));
SELECT pg_temp.expect_true('a second purge deletes nothing', public.purge_inactive_auth_sessions() = 0);

-- Internal: no client role can run it
SET LOCAL ROLE authenticated;
SELECT pg_temp.expect_denied('authenticated cannot purge', 'SELECT public.purge_inactive_auth_sessions()');
RESET ROLE;
SET LOCAL ROLE anon;
SELECT pg_temp.expect_denied('anon cannot purge', 'SELECT public.purge_inactive_auth_sessions()');
RESET ROLE;
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_denied('service_role cannot purge', 'SELECT public.purge_inactive_auth_sessions()');
RESET ROLE;

-- Scheduled every night with pg_cron
SELECT pg_temp.expect_true('purge job is scheduled every night',
  (SELECT count(*) = 1 AND bool_and(schedule = '53 3 * * *' AND command LIKE '%purge_inactive_auth_sessions%')
   FROM cron.job WHERE jobname = 'purge-inactive-auth-sessions'));

ROLLBACK;
