-- Booked wish removal alerts: a closed alert is deleted the night after, an
-- alert never closed one year after the removal.
--
-- booked_wish_removals (20261030100002) keeps, for a person who booked a wish
-- the owner then removed, the wish name, the booked quantity, the wishlist
-- name and the owner's pseudo, to show them a home card. The person closes the
-- alert by swiping the card (dismiss_booked_wish_removal sets dismissed_at),
-- and from then on nothing reads the row: the app lists only the alerts with
-- no dismissed_at, nothing can reopen one, and no other function or query of
-- the repository reads the table. Yet the row stayed until one of the two
-- accounts was deleted.
--
-- A pg_cron job now deletes every night the closed alerts, and the alerts
-- never closed whose wish was removed more than 364 days ago: a booker who has
-- not opened the app for a year would otherwise keep them as long as both
-- accounts exist. The job runs once a day, so an alert can live up to one day
-- past the retention: 364 days keeps it under one year.
--
-- Realtime: a DELETE on a table with RLS reaches every subscriber of the table
-- with the primary key only (Postgres Changes cannot filter DELETEs), and the
-- app reloads its pending alerts on any event of its channel. At 03:29 UTC few
-- apps are open, and the reload only reads the caller's own pending rows.

-- Deletes the closed alerts and the alerts older than the retention, and
-- returns how many. Internal: run by pg_cron as postgres, so no client can
-- call it. The retention of the alerts never closed is spelled once, in
-- v_retention, and must stay one day under the one year of the privacy
-- policy.
CREATE OR REPLACE FUNCTION public.purge_dismissed_booked_wish_removals()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_retention constant interval := interval '364 days';
  v_deleted integer;
BEGIN
  DELETE FROM public.booked_wish_removals r
  WHERE r.dismissed_at IS NOT NULL
     OR r.removed_at < now() - v_retention;
  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  RETURN v_deleted;
END;
$$;

REVOKE ALL ON FUNCTION public.purge_dismissed_booked_wish_removals() FROM PUBLIC, anon, authenticated, service_role;

-- The job runs the function as postgres: it must be able to delete from the
-- table.
DO $$
BEGIN
  IF NOT has_table_privilege(current_user, 'public.booked_wish_removals', 'DELETE') THEN
    RAISE EXCEPTION '% has no DELETE on public.booked_wish_removals: the purge job would fail every night', current_user;
  END IF;
END $$;

-- Every night at 03:29 UTC. Scheduling by name replaces an existing job (as
-- for purge-user-card-states), so this stays idempotent.
-- No grant on the cron schema: Supabase's after-create hook of the extension
-- already gives postgres USAGE on it.
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;

SELECT cron.schedule(
  'purge-dismissed-booked-wish-removals',
  '29 3 * * *',
  $cron$SELECT public.purge_dismissed_booked_wish_removals()$cron$
);

-- Tests: supabase-tests/booked_wish_removals_purge.sql.
--
-- Verification:
--   SELECT jobname, schedule, username FROM cron.job
--   WHERE jobname = 'purge-dismissed-booked-wish-removals'; -- one row, 29 3 * * *, postgres
--   SELECT count(*) FROM public.booked_wish_removals
--   WHERE dismissed_at < now() - interval '1 day'
--      OR removed_at < now() - interval '1 year'; -- 0 after the first night
