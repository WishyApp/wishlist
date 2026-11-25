-- Purge of the closed booked wish removal alerts, and of the ones never
-- closed after 364 days
-- (20261126120000_purge_dismissed_booked_wish_removals).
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

-- Fixtures: O removed wishes booked by A. Alerts written as postgres, as the
-- triggers would.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-d0e1-0000000000f1'),
  ('00000000-0000-4000-d0e1-0000000000f2');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-d0e1-0000000000f1', 'bwrp_owner'),
  ('00000000-0000-4000-d0e1-0000000000f2', 'bwrp_a');

INSERT INTO public.booked_wish_removals
  (booker_id, owner_id, owner_pseudo, wish_id, wish_name, quantity, wishlist_name, removed_at, dismissed_at)
VALUES
  -- Closed long ago, closed a minute ago: purged.
  ('00000000-0000-4000-d0e1-0000000000f2', '00000000-0000-4000-d0e1-0000000000f1', 'bwrp_owner',
   990001, 'closed long ago', 1, 'List', now() - interval '400 days', now() - interval '300 days'),
  ('00000000-0000-4000-d0e1-0000000000f2', '00000000-0000-4000-d0e1-0000000000f1', 'bwrp_owner',
   990002, 'closed now', 1, 'List', now() - interval '2 days', now() - interval '1 minute'),
  -- Never closed, removed more than 364 days ago: purged.
  ('00000000-0000-4000-d0e1-0000000000f2', '00000000-0000-4000-d0e1-0000000000f1', 'bwrp_owner',
   990003, 'pending too old', 1, 'List', now() - interval '364 days 1 hour', NULL),
  -- Never closed, just inside the retention, or recent: kept, the card still
  -- has to show.
  ('00000000-0000-4000-d0e1-0000000000f2', '00000000-0000-4000-d0e1-0000000000f1', 'bwrp_owner',
   990005, 'pending old', 1, 'List', now() - interval '363 days 23 hours', NULL),
  ('00000000-0000-4000-d0e1-0000000000f2', '00000000-0000-4000-d0e1-0000000000f1', 'bwrp_owner',
   990004, 'pending new', 1, 'List', now(), NULL);

SELECT pg_temp.expect_true('purge deletes the two closed alerts and the one open for more than 364 days',
  public.purge_dismissed_booked_wish_removals() = 3);
SELECT pg_temp.expect_true('open alerts younger than 364 days stay',
  (SELECT array_agg(wish_id ORDER BY wish_id) FROM public.booked_wish_removals
   WHERE booker_id = '00000000-0000-4000-d0e1-0000000000f2')
  = ARRAY[990004, 990005]::bigint[]);
SELECT pg_temp.expect_true('a second purge deletes nothing',
  public.purge_dismissed_booked_wish_removals() = 0);

-- Internal: no client role can run it
SET LOCAL ROLE authenticated;
SELECT pg_temp.expect_denied('authenticated cannot purge', 'SELECT public.purge_dismissed_booked_wish_removals()');
RESET ROLE;
SET LOCAL ROLE anon;
SELECT pg_temp.expect_denied('anon cannot purge', 'SELECT public.purge_dismissed_booked_wish_removals()');
RESET ROLE;
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_denied('service_role cannot purge', 'SELECT public.purge_dismissed_booked_wish_removals()');
RESET ROLE;

-- Scheduled every night with pg_cron
SELECT pg_temp.expect_true('purge job is scheduled every night',
  (SELECT count(*) = 1 AND bool_and(schedule = '29 3 * * *' AND command LIKE '%purge_dismissed_booked_wish_removals%')
   FROM cron.job WHERE jobname = 'purge-dismissed-booked-wish-removals'));

ROLLBACK;
