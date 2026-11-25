-- Purge of auth.audit_log_entries after 89 days
-- (20261124110000_purge_auth_audit_log).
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

-- Fixtures: entries on both sides of the 89-day retention, which keeps rows
-- under the 90 days of the privacy policy despite the daily run. No
-- ip_address: the auth schema of the test image predates that column.
INSERT INTO auth.audit_log_entries (id, payload, created_at) VALUES
  ('00000000-0000-4000-a0d1-000000000001', '{"action":"login"}', now() - interval '400 days'),
  ('00000000-0000-4000-a0d1-000000000002', '{"action":"login"}', now() - interval '89 days 1 hour'),
  ('00000000-0000-4000-a0d1-000000000003', '{"action":"login"}', now() - interval '88 days 23 hours'),
  ('00000000-0000-4000-a0d1-000000000004', '{"action":"login"}', now());

SELECT pg_temp.expect_true('purge deletes the two entries older than 89 days',
  public.purge_auth_audit_log() = 2);
SELECT pg_temp.expect_true('recent entries stay',
  (SELECT array_agg(id ORDER BY id) FROM auth.audit_log_entries
   WHERE id::text LIKE '00000000-0000-4000-a0d1-%')
  = ARRAY['00000000-0000-4000-a0d1-000000000003', '00000000-0000-4000-a0d1-000000000004']::uuid[]);
SELECT pg_temp.expect_true('a second purge deletes nothing', public.purge_auth_audit_log() = 0);

-- Internal: no client role can run it
SET LOCAL ROLE authenticated;
SELECT pg_temp.expect_denied('authenticated cannot purge', 'SELECT public.purge_auth_audit_log()');
RESET ROLE;
SET LOCAL ROLE anon;
SELECT pg_temp.expect_denied('anon cannot purge', 'SELECT public.purge_auth_audit_log()');
RESET ROLE;
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_denied('service_role cannot purge', 'SELECT public.purge_auth_audit_log()');
RESET ROLE;

-- Scheduled every night with pg_cron
SELECT pg_temp.expect_true('purge job is scheduled every night',
  (SELECT count(*) = 1 AND bool_and(schedule = '41 3 * * *' AND command LIKE '%purge_auth_audit_log%')
   FROM cron.job WHERE jobname = 'purge-auth-audit-log'));

ROLLBACK;
