-- Daily job of the push notifications: queues what depends on the calendar.
--
-- pg_cron runs enqueue_daily_notifications every hour on the hour; it acts only
-- from 9:00 to 11:59 in Paris (so three runs a day, whatever the daylight saving
-- time) and does nothing the other 21 hours. A run missed at 9:00 (outage,
-- deploy, lock) is made up for at 10:00 or 11:00, the same Paris day, so what
-- is queued is still true. Running it several times a day is harmless: the
-- dedupe_key of every notification makes a second queuing a no-op.
--
-- Nothing is queued for a person without a device token (has_device_token).
--
-- One block per kind of notification, each one counted in the result (number of
-- rows inserted). Later kinds (reminders) add their block.
--
-- friend_birthday: 7 days before the birthday of a friend (accepted friendship,
-- either direction), if the friend has an active list, one that friends can
-- read (public, not archived, not closed, with at least one wish): otherwise
-- there is nothing to offer them. The next occurrence follows Birthday.upcomingIn
-- of the app: a 29 February birthday is celebrated on 28 February in a common
-- year.
--   data:       friend_id, friend_pseudo, birthday (ISO date of the occurrence)
--   dedupe_key: friend_id || ':' || ISO date of the occurrence (a corrected
--               birthday reaches the friends, a date changed and put back does
--               not send twice)
--
-- Internal: no grant, run by pg_cron as postgres.
--
-- Tests: supabase-tests/notifications_daily.sql.

CREATE OR REPLACE FUNCTION public.enqueue_daily_notifications(
  p_now timestamptz DEFAULT now()
)
RETURNS integer
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
  v_today date := (p_now AT TIME ZONE 'Europe/Paris')::date;
  v_total integer := 0;
  v_rows integer;
BEGIN
  IF extract(hour FROM p_now AT TIME ZONE 'Europe/Paris') NOT BETWEEN 9 AND 11 THEN
    RETURN 0;
  END IF;

  -- friend_birthday
  -- Next occurrence from the Paris date: this year's, else next year's.
  WITH next_birthday AS (
    SELECT b.profile_id, p.pseudo, min(o.occurrence) AS occurrence
    FROM public.profile_birthdays b
    JOIN public.profiles p ON p.id = b.profile_id
    CROSS JOIN LATERAL (
      SELECT make_date(
        y.year, b.month,
        CASE
          WHEN b.month = 2 AND b.day = 29
               AND extract(day FROM make_date(y.year, 3, 1) - 1) <> 29 THEN 28
          ELSE b.day
        END
      ) AS occurrence
      FROM (VALUES (extract(year FROM v_today)::int),
                   (extract(year FROM v_today)::int + 1)) AS y(year)
    ) o
    WHERE o.occurrence >= v_today
    GROUP BY b.profile_id, p.pseudo
  ),
  due AS (
    SELECT nb.profile_id, nb.pseudo, nb.occurrence
    FROM next_birthday nb
    WHERE nb.occurrence = v_today + 7
      AND EXISTS (
        SELECT 1
        FROM public.wishlists w
        WHERE w.id_owner = nb.profile_id
          AND w.visibility = 'public'
          AND w.deleted_at IS NULL
          AND NOT w.is_closed
          AND EXISTS (SELECT 1 FROM public.wishs ws WHERE ws.wishlist_id = w.id)
      )
  ),
  friends AS (
    SELECT d.profile_id, d.pseudo, d.occurrence,
      CASE WHEN f.requester_id = d.profile_id THEN f.receiver_id ELSE f.requester_id END AS recipient
    FROM due d
    JOIN public.friendships f
      ON f.status = 'accepted'
     AND d.profile_id IN (f.requester_id, f.receiver_id)
  )
  INSERT INTO public.notifications (recipient_id, type, dedupe_key, data)
  SELECT fr.recipient, 'friend_birthday',
    fr.profile_id::text || ':' || to_char(fr.occurrence, 'YYYY-MM-DD'),
    jsonb_build_object(
      'friend_id', fr.profile_id,
      'friend_pseudo', COALESCE(fr.pseudo, ''),
      'birthday', fr.occurrence
    )
  FROM friends fr
  WHERE public.has_device_token(fr.recipient)
  ON CONFLICT (recipient_id, type, dedupe_key) DO NOTHING;
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  v_total := v_total + v_rows;

  RETURN v_total;
END $$;

REVOKE ALL ON FUNCTION public.enqueue_daily_notifications(timestamptz)
  FROM PUBLIC, anon, authenticated, service_role;

DO $$
BEGIN
  IF NOT has_table_privilege(current_user, 'public.notifications', 'INSERT') THEN
    RAISE EXCEPTION '% has no INSERT on public.notifications: the daily job would fail every hour', current_user;
  END IF;
END $$;

CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;

-- Every hour on the hour. Scheduling by name replaces an existing job.
SELECT cron.schedule(
  'daily-notifications',
  '0 * * * *',
  $cron$SELECT public.enqueue_daily_notifications()$cron$
);
