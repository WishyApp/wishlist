-- Own reminders of the push notifications, added to the daily job.
--
-- Redefines enqueue_daily_notifications (20261208100002): the friend_birthday
-- block is unchanged, two blocks are added. The cron job does not change, nor
-- does the window (9:00 to 11:59 Paris, three runs a day: a missed run is made
-- up for the same day, and the dedupe_key of every block makes the others a
-- no-op). Nothing is queued for a person without a device token
-- (has_device_token), in any block.
--
-- own_birthday_reminder: 30 days before one's own birthday, same occurrence
-- rule as friend_birthday (a 29 February birthday falls on 28 February in a
-- common year).
--   data:       has_wishlist (JSON boolean)
--   dedupe_key: the full date of the occurrence (ISO). A corrected birthday
--               is another key, so it gets its own reminder; one sent for a
--               date stays, so a date changed and put back is not sent twice.
--               When the birthday changes or is removed the reminders still
--               to send (pending, failed) are deleted: they name the old date.
--
-- christmas_reminder: on 25 November (Paris date), for every profile.
--   data:       has_wishlist (JSON boolean)
--   dedupe_key: year
--
-- has_wishlist picks the text of the notification: true if the person owns, or
-- is an accepted member of, at least one list that is not archived and has at
-- least one wish. end_date, is_closed and visibility are ignored.
--
-- Someone born in December gets both reminders a few days apart: two
-- occasions, kept separate.
--
-- Internal: no grant, run by pg_cron as postgres.

-- A birthday changed or removed: the own_birthday_reminder rows not sent yet
-- (pending, failed) are about a date that is no longer the person's.
CREATE OR REPLACE FUNCTION public.purge_own_birthday_reminders()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  DELETE FROM public.notifications n
  WHERE n.type = 'own_birthday_reminder'
    AND n.recipient_id = OLD.profile_id
    AND n.status IN ('pending', 'failed');
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.purge_own_birthday_reminders() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS purge_own_birthday_reminders_delete ON public.profile_birthdays;
CREATE TRIGGER purge_own_birthday_reminders_delete
  AFTER DELETE ON public.profile_birthdays
  FOR EACH ROW
  EXECUTE FUNCTION public.purge_own_birthday_reminders();

DROP TRIGGER IF EXISTS purge_own_birthday_reminders_update ON public.profile_birthdays;
CREATE TRIGGER purge_own_birthday_reminders_update
  AFTER UPDATE OF month, day ON public.profile_birthdays
  FOR EACH ROW
  WHEN (OLD.month IS DISTINCT FROM NEW.month OR OLD.day IS DISTINCT FROM NEW.day)
  EXECUTE FUNCTION public.purge_own_birthday_reminders();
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

  -- own_birthday_reminder
  INSERT INTO public.notifications (recipient_id, type, dedupe_key, data)
  SELECT b.profile_id, 'own_birthday_reminder',
    to_char(o.occurrence, 'YYYY-MM-DD'),
    jsonb_build_object('has_wishlist', EXISTS (
        SELECT 1
        FROM public.wishlists w
        WHERE w.deleted_at IS NULL
          AND (
            w.id_owner = b.profile_id
            OR EXISTS (
              SELECT 1 FROM public.wishlist_collaborators c
              WHERE c.wishlist_id = w.id AND c.user_id = b.profile_id AND c.status = 'accepted'
            )
          )
          AND EXISTS (SELECT 1 FROM public.wishs ws WHERE ws.wishlist_id = w.id)
      ))
  FROM public.profile_birthdays b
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
  WHERE o.occurrence = v_today + 30
    AND public.has_device_token(b.profile_id)
  ON CONFLICT (recipient_id, type, dedupe_key) DO NOTHING;
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  v_total := v_total + v_rows;

  -- christmas_reminder: one set-based insert for every profile.
  IF extract(month FROM v_today) = 11 AND extract(day FROM v_today) = 25 THEN
    INSERT INTO public.notifications (recipient_id, type, dedupe_key, data)
    SELECT p.id, 'christmas_reminder',
      extract(year FROM v_today)::int::text,
      jsonb_build_object('has_wishlist', EXISTS (
        SELECT 1
        FROM public.wishlists w
        WHERE w.deleted_at IS NULL
          AND (
            w.id_owner = p.id
            OR EXISTS (
              SELECT 1 FROM public.wishlist_collaborators c
              WHERE c.wishlist_id = w.id AND c.user_id = p.id AND c.status = 'accepted'
            )
          )
          AND EXISTS (SELECT 1 FROM public.wishs ws WHERE ws.wishlist_id = w.id)
      ))
    FROM public.profiles p
    WHERE public.has_device_token(p.id)
    ON CONFLICT (recipient_id, type, dedupe_key) DO NOTHING;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    v_total := v_total + v_rows;
  END IF;

  RETURN v_total;
END $$;

-- Same access as before: internal only.
REVOKE ALL ON FUNCTION public.enqueue_daily_notifications(timestamptz)
  FROM PUBLIC, anon, authenticated, service_role;
