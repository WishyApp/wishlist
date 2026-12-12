-- Outbox of the push notifications, and what queues the friends and bookings
-- ones.
--
-- One row of notifications is one push to send to one person. Whatever decides
-- a notification (a trigger, a daily job) queues it with enqueue_notification;
-- send-push (Edge Function, service role) claims the pending rows and sends
-- them to the tokens of device_tokens. Nothing here sends anything.
--
-- dedupe_key tells an event from its repeat: UNIQUE (recipient_id, type,
-- dedupe_key) and ON CONFLICT DO NOTHING make queuing twice harmless. The key
-- is chosen by the producer (an id, or an id and a day).
--
-- Privacy: a booking NEVER queues a notification for the owner of the wish or
-- the members of its wishlist, that would reveal the surprise. Only the people
-- who booked a wish hear about it (changed, removed), and never about their own
-- edit. The names copied into data are read when the event happens.
--
-- Access: RLS is on, there is no policy and no grant for the clients. The
-- triggers below are SECURITY DEFINER, so they write as the table owner. The
-- service role reads and updates rows directly.
--
-- Consent: nothing is queued for a person who has no device token (see
-- has_device_token): without a registered device there is nobody to push to,
-- and the log would keep names for 90 days for nothing. A person who enables
-- notifications later only gets what happens from then on.
--
-- Data minimisation: the rows hold names and ids of other people, so they
-- follow what the privacy policy says. When an account is deleted, the rows of
-- the OTHER people that carry its pseudo, ids, wish or list names are deleted
-- (purge_notifications_about, BEFORE DELETE on profiles); when a birthday is
-- removed or changed, the friend_birthday rows that copied it are deleted. The
-- delivered_tokens column holds a SHA-256 hash of each token (token_hash), never
-- the token itself.
--
-- Retention: every row is purged 90 days after its creation, whatever its
-- status (pg_cron, every night). A row still pending or failed by then will
-- never be sent (send-push skips rows more than 24 hours late).
--
-- Contract with send-push, keys of notifications.data:
--   friend_request, friend_accepted: actor_id, actor_pseudo
--   booked_wish_updated:             actor_id, owner_id, actor_pseudo, wish_id,
--                                    wishlist_id, wish_name
--   booked_wish_removed:             owner_id, owner_pseudo, wish_name, wishlist_name
-- Every row carries the ids of the people its text names (actor_id, friend_id,
-- owner_id, booker_id): purge_notifications_about finds the rows to delete on
-- them alone, so that it keeps working once the row that linked them (the log,
-- a removal, a request, a wishlist) is gone.
--
-- Tests: supabase-tests/notifications_friends_bookings.sql.

-- 1. Types
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type
    WHERE typname = 'notification_type' AND typnamespace = 'public'::regnamespace
  ) THEN
    CREATE TYPE public.notification_type AS ENUM (
      'friend_request',
      'friend_accepted',
      'friend_birthday',
      'booked_wish_updated',
      'booked_wish_removed',
      'collab_invited',
      'collab_invitation_accepted',
      'collab_wishes_added',
      'receipt_requested',
      'receipt_confirmed',
      'own_birthday_reminder',
      'christmas_reminder'
    );
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_type
    WHERE typname = 'notification_status' AND typnamespace = 'public'::regnamespace
  ) THEN
    CREATE TYPE public.notification_status AS ENUM (
      'pending', 'sending', 'sent', 'failed', 'skipped'
    );
  END IF;
END $$;

-- 2. Table
CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_id uuid NOT NULL REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE CASCADE,
  type public.notification_type NOT NULL,
  activity_id uuid REFERENCES public.wishlist_activities (id) ON DELETE SET NULL,
  data jsonb NOT NULL,
  dedupe_key text NOT NULL,
  status public.notification_status NOT NULL DEFAULT 'pending',
  send_after timestamptz NOT NULL DEFAULT now(),
  claimed_at timestamptz,
  delivered_tokens text[] NOT NULL DEFAULT '{}',
  attempts smallint NOT NULL DEFAULT 0,
  last_error text,
  created_at timestamptz NOT NULL DEFAULT now(),
  sent_at timestamptz,
  CONSTRAINT notifications_recipient_type_dedupe_key UNIQUE (recipient_id, type, dedupe_key)
);

-- send-push claims the rows to send by status and send_after. recipient_id is
-- covered by the unique constraint; activity_id has its own index (foreign key
-- of the ON DELETE SET NULL).
CREATE INDEX IF NOT EXISTS notifications_status_send_after_idx
  ON public.notifications (status, send_after);
CREATE INDEX IF NOT EXISTS notifications_activity_id_idx
  ON public.notifications (activity_id);

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.notifications FROM PUBLIC, anon, authenticated;

-- SHA-256 (hex) of a device token: what delivered_tokens keeps, so that raw FCM
-- tokens do not stay 90 days in the log. Compared with the hash of
-- device_tokens.token wherever delivered_tokens is read.
CREATE OR REPLACE FUNCTION public.token_hash(p_token text)
RETURNS text
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $$
  SELECT encode(sha256(convert_to(p_token, 'UTF8')), 'hex');
$$;

REVOKE ALL ON FUNCTION public.token_hash(text) FROM PUBLIC, anon, authenticated;

-- 3. Queuing. Internal: no grant. The SECURITY DEFINER triggers and the
-- postgres jobs call it as the owner.
--
-- Every producer goes through enqueue_notification or checks has_device_token
-- itself (the daily jobs insert in bulk).
CREATE OR REPLACE FUNCTION public.has_device_token(p_user uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path = ''
AS $$
  SELECT EXISTS (SELECT 1 FROM public.device_tokens d WHERE d.user_id = p_user);
$$;

REVOKE ALL ON FUNCTION public.has_device_token(uuid) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.enqueue_notification(
  p_recipient uuid,
  p_type public.notification_type,
  p_dedupe_key text,
  p_data jsonb,
  p_activity_id uuid DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF p_recipient IS NULL OR NOT public.has_device_token(p_recipient) THEN
    RETURN;
  END IF;

  INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, activity_id)
  VALUES (p_recipient, p_type, p_dedupe_key, p_data, p_activity_id)
  ON CONFLICT (recipient_id, type, dedupe_key) DO NOTHING;
END $$;

REVOKE ALL ON FUNCTION public.enqueue_notification(uuid, public.notification_type, text, jsonb, uuid)
  FROM PUBLIC, anon, authenticated;

-- 4. Friends. A request is announced once a day per pair of people (delete and
-- re-send does not ring twice); an acceptance once per friendship.
CREATE OR REPLACE FUNCTION public.notify_friendship_event()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_pseudo text;
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.status = 'pending' THEN
      SELECT COALESCE(p.pseudo, '') INTO v_pseudo
      FROM public.profiles p WHERE p.id = NEW.requester_id;
      PERFORM public.enqueue_notification(
        NEW.receiver_id, 'friend_request',
        NEW.requester_id::text || ':' || public.paris_today()::text,
        jsonb_build_object('actor_id', NEW.requester_id, 'actor_pseudo', COALESCE(v_pseudo, ''))
      );
      -- Cancelled then sent again the same Paris day: the skipped row of the
      -- first request holds the key, so the queuing above did nothing. Revive
      -- it (delivered_tokens kept: a device already rung is not rung twice).
      IF public.has_device_token(NEW.receiver_id) THEN
        UPDATE public.notifications n
        SET status = 'pending',
            send_after = now(),
            claimed_at = NULL,
            attempts = 0,
            last_error = NULL,
            data = jsonb_build_object('actor_id', NEW.requester_id, 'actor_pseudo', COALESCE(v_pseudo, ''))
        WHERE n.recipient_id = NEW.receiver_id
          AND n.type = 'friend_request'
          AND n.dedupe_key = NEW.requester_id::text || ':' || public.paris_today()::text
          AND n.status = 'skipped';
      END IF;
    END IF;
  ELSIF OLD.status = 'pending' AND NEW.status = 'accepted' THEN
    SELECT COALESCE(p.pseudo, '') INTO v_pseudo
    FROM public.profiles p WHERE p.id = NEW.receiver_id;
    PERFORM public.enqueue_notification(
      NEW.requester_id, 'friend_accepted', NEW.id::text,
      jsonb_build_object('actor_id', NEW.receiver_id, 'actor_pseudo', COALESCE(v_pseudo, ''))
    );
  END IF;
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.notify_friendship_event() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS notify_friendship_insert ON public.friendships;
CREATE TRIGGER notify_friendship_insert
  AFTER INSERT ON public.friendships
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_friendship_event();

DROP TRIGGER IF EXISTS notify_friendship_status ON public.friendships;
CREATE TRIGGER notify_friendship_status
  AFTER UPDATE OF status ON public.friendships
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_friendship_event();

-- A friendship row deleted (request cancelled, friend removed): what is still
-- to send about it is dropped, a request nobody can find must not ring. Only
-- pending and failed rows: a row being sent is out of reach. The friend_birthday
-- rows between the two people go: deleted if not started (pending, failed, skipped), emptied (key kept) if sent; a row being sent is emptied and skipped.
CREATE OR REPLACE FUNCTION public.skip_friendship_notifications()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.notifications n
  SET status = 'skipped'
  WHERE n.status IN ('pending', 'failed')
    AND (
      (n.type = 'friend_request' AND n.recipient_id = OLD.receiver_id
        AND n.dedupe_key LIKE OLD.requester_id::text || ':%')
      OR (n.type = 'friend_accepted' AND n.recipient_id = OLD.requester_id
        AND n.dedupe_key = OLD.id::text)
    );
  -- No longer friends: the birthday dates they were sent go too. Rows not
  -- started (pending, failed, skipped) are deleted; a sent row is emptied, a sending row emptied and skipped (only friend_id stays, for the purge of
  -- an account) and kept with its key: deleted, the key would be free and
  -- friends again the same morning the 9-11h job would send the same push twice.
  UPDATE public.notifications n
  SET data = jsonb_build_object('friend_id', n.data -> 'friend_id'),
      -- A row being sent is skipped (claimed_at kept): its run, which already
      -- holds the text, ends with finish returning false, and nothing ever
      -- reclaims a nameless row.
      status = CASE WHEN n.status = 'sending'
                    THEN 'skipped'::public.notification_status ELSE n.status END
  WHERE n.type = 'friend_birthday' AND n.status IN ('sent', 'sending')
    AND (
      (n.recipient_id = OLD.receiver_id AND n.data ->> 'friend_id' = OLD.requester_id::text)
      OR (n.recipient_id = OLD.requester_id AND n.data ->> 'friend_id' = OLD.receiver_id::text)
    );
  DELETE FROM public.notifications n
  WHERE n.type = 'friend_birthday'
    -- A skipped row that no longer carries its birthday was emptied above: it
    -- keeps the key, it stays.
    AND (n.status IN ('pending', 'failed') OR (n.status = 'skipped' AND n.data ? 'birthday'))
    AND (
      (n.recipient_id = OLD.receiver_id AND n.data ->> 'friend_id' = OLD.requester_id::text)
      OR (n.recipient_id = OLD.requester_id AND n.data ->> 'friend_id' = OLD.receiver_id::text)
    );
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.skip_friendship_notifications() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS skip_friendship_notifications ON public.friendships;
CREATE TRIGGER skip_friendship_notifications
  AFTER DELETE ON public.friendships
  FOR EACH ROW
  EXECUTE FUNCTION public.skip_friendship_notifications();

-- A request accepted before its notification went out: the receiver already
-- knows (they just accepted), a "new request" ring would come late and wrong.
-- Same rows and same key logic as the delete trigger above: pending and failed
-- friend_request rows (a revived one included) of that requester.
CREATE OR REPLACE FUNCTION public.skip_friend_request_on_accept()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.notifications n
  SET status = 'skipped'
  WHERE n.status IN ('pending', 'failed')
    AND n.type = 'friend_request'
    AND n.recipient_id = NEW.receiver_id
    AND n.dedupe_key LIKE NEW.requester_id::text || ':%';
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.skip_friend_request_on_accept() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS skip_friend_request_on_accept ON public.friendships;
CREATE TRIGGER skip_friend_request_on_accept
  AFTER UPDATE OF status ON public.friendships
  FOR EACH ROW
  WHEN (OLD.status IS DISTINCT FROM 'accepted' AND NEW.status = 'accepted')
  EXECUTE FUNCTION public.skip_friend_request_on_accept();

-- 5. A wish somebody booked was changed. Reads the log of the wishlist
-- (wishlist_activities, written for statements with a user behind them): only
-- an edit of the content of the wish counts (name, description, price,
-- currency, link, image, quantity), not a favourite or a move. The bookers
-- are told, except the person who made the change. Nobody else: the owner and
-- the members must not learn who booked.
--
-- Not told, as in record_booked_wish_removals: a booker once the owner has
-- received what was booked (nothing left to buy, so an edit is noise), and the
-- owner who booked their own wish. Also not told: a booker whose own receipt
-- request was answered "received" (the owner confirmed that booker's gift,
-- even if other bookings of the wish are still open). The state of the list (closed, archived,
-- after the party) does not filter: an edit of a wish still booked is worth
-- knowing whatever the list became (decision of the owner of the app).
-- wish_fully_received applies the "received" rule of record_booked_wish_removals
-- (that migration is merged, it cannot be changed to call this one).
CREATE OR REPLACE FUNCTION public.wish_fully_received(
  p_wish_id bigint,
  p_owner_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path = ''
AS $$
  SELECT COALESCE((
    SELECT SUM(c.quantity)
    FROM public.user_completed_wishs c
    WHERE c.wish_id = p_wish_id AND c.user_id = p_owner_id
  ), 0) >= COALESCE((
    SELECT SUM(b.quantity)
    FROM public.wish_taken_by_user b
    WHERE b.wish_id = p_wish_id
  ), 0);
$$;

REVOKE ALL ON FUNCTION public.wish_fully_received(bigint, uuid) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.notify_booked_wish_updated()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_pseudo text;
BEGIN
  IF NEW.action <> 'wish_updated' OR NEW.wish_id IS NULL
     OR jsonb_typeof(NEW.metadata -> 'fields') IS DISTINCT FROM 'array'
     OR NOT EXISTS (
       SELECT 1 FROM jsonb_array_elements_text(NEW.metadata -> 'fields') AS f(name)
       WHERE f.name = ANY (ARRAY['name', 'description', 'price', 'currency',
                                 'link_url', 'icon_url', 'quantity'])
     ) THEN
    RETURN NULL;
  END IF;

  -- A move (wishlist_id among the fields) is not an edit, even when it
  -- carries a quantity change: restore_completed_wish brings a wish back to a
  -- list and raises its quantity to what was booked and received.
  IF EXISTS (
    SELECT 1 FROM jsonb_array_elements_text(NEW.metadata -> 'fields') AS f(name)
    WHERE f.name = 'wishlist_id'
  ) THEN
    RETURN NULL;
  END IF;

  SELECT COALESCE(p.pseudo, '') INTO v_pseudo
  FROM public.profiles p WHERE p.id = NEW.actor_id;

  PERFORM public.enqueue_notification(
    t.user_id, 'booked_wish_updated', NEW.id::text,
    jsonb_build_object(
      'actor_id', NEW.actor_id,
      'owner_id', wl.id_owner,
      'actor_pseudo', COALESCE(v_pseudo, ''),
      'wish_id', NEW.wish_id,
      'wishlist_id', NEW.wishlist_id,
      'wish_name', COALESCE(NEW.metadata ->> 'wish_name', '')
    ),
    NEW.id
  )
  FROM public.wish_taken_by_user t
  JOIN public.wishs w ON w.id = t.wish_id
  JOIN public.wishlists wl ON wl.id = w.wishlist_id
  WHERE t.wish_id = NEW.wish_id
    AND t.user_id IS DISTINCT FROM NEW.actor_id
    AND t.user_id <> wl.id_owner
    AND NOT public.wish_fully_received(w.id, wl.id_owner)
    AND NOT EXISTS (
      SELECT 1 FROM public.receipt_requests r
      WHERE r.booker_id = t.user_id AND r.wish_id = w.id AND r.answer = 'received'
    );

  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.notify_booked_wish_updated() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS notify_booked_wish_updated ON public.wishlist_activities;
CREATE TRIGGER notify_booked_wish_updated
  AFTER INSERT ON public.wishlist_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_booked_wish_updated();

-- 6. A wish somebody booked was removed. booked_wish_removals already applies
-- every rule (event over, after-the-party window, wish received, owner's own
-- bookings): each row it gets is a person to tell, except the person who
-- removed it (a collaborator who had booked the wish before joining).
CREATE OR REPLACE FUNCTION public.notify_booked_wish_removed()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.booker_id = auth.uid() THEN
    RETURN NULL;
  END IF;

  PERFORM public.enqueue_notification(
    NEW.booker_id, 'booked_wish_removed', NEW.id::text,
    jsonb_build_object(
      'owner_id', NEW.owner_id,
      'owner_pseudo', NEW.owner_pseudo,
      'wish_name', NEW.wish_name,
      'wishlist_name', NEW.wishlist_name
    )
  );
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.notify_booked_wish_removed() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS notify_booked_wish_removed ON public.booked_wish_removals;
CREATE TRIGGER notify_booked_wish_removed
  AFTER INSERT ON public.booked_wish_removals
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_booked_wish_removed();

-- 6b. Account deleted: the rows of the other people that carry what it wrote
-- or owned go with it. BEFORE DELETE on profiles. The rows are found on the ids
-- they carry in data alone (actor_id, friend_id, owner_id, booker_id: see the
-- contract above), never through a row that links them to the account (the log,
-- a removal, a request, a wishlist): those can be gone already (a removal purged
-- after its dismissal, a request cancelled, a list deleted) while the row stays
-- for 90 days. Deleting the rows first also keeps the activity_id foreign key
-- out of the cascade that deletes the log.
CREATE OR REPLACE FUNCTION public.purge_notifications_about(p_user uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  DELETE FROM public.notifications n
  WHERE n.recipient_id <> p_user
    AND (
      n.data ->> 'actor_id' = p_user::text
      OR n.data ->> 'friend_id' = p_user::text
      OR n.data ->> 'owner_id' = p_user::text
      OR n.data ->> 'booker_id' = p_user::text
    );
END $$;

REVOKE ALL ON FUNCTION public.purge_notifications_about(uuid) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.purge_notifications_about_trigger()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  PERFORM public.purge_notifications_about(OLD.id);
  RETURN OLD;
END $$;

REVOKE ALL ON FUNCTION public.purge_notifications_about_trigger() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS purge_notifications_about ON public.profiles;
CREATE TRIGGER purge_notifications_about
  BEFORE DELETE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.purge_notifications_about_trigger();

-- A birthday removed or changed: the friend_birthday rows that copied it go,
-- they hold the date. Pending, failed, skipped with a birthday: deleted. Sent: emptied. Sending: emptied and skipped but kept with their key
-- (a birthday changed and put back the same morning must not send it twice);
-- friend_id stays so that the purge of an account still finds them.
CREATE OR REPLACE FUNCTION public.purge_friend_birthday_notifications()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.notifications n
  SET data = jsonb_build_object('friend_id', n.data -> 'friend_id'),
      -- A row being sent is skipped (claimed_at kept): its run, which already
      -- holds the text, ends with finish returning false, and nothing ever
      -- reclaims a nameless row.
      status = CASE WHEN n.status = 'sending'
                    THEN 'skipped'::public.notification_status ELSE n.status END
  WHERE n.type = 'friend_birthday' AND n.status IN ('sent', 'sending')
    AND n.data ->> 'friend_id' = OLD.profile_id::text;
  DELETE FROM public.notifications n
  WHERE n.type = 'friend_birthday'
    -- A skipped row that no longer carries its birthday was emptied above: it
    -- keeps the key, it stays.
    AND (n.status IN ('pending', 'failed') OR (n.status = 'skipped' AND n.data ? 'birthday'))
    AND n.data ->> 'friend_id' = OLD.profile_id::text;
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.purge_friend_birthday_notifications() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS purge_friend_birthday_notifications_delete ON public.profile_birthdays;
CREATE TRIGGER purge_friend_birthday_notifications_delete
  AFTER DELETE ON public.profile_birthdays
  FOR EACH ROW
  EXECUTE FUNCTION public.purge_friend_birthday_notifications();

DROP TRIGGER IF EXISTS purge_friend_birthday_notifications_update ON public.profile_birthdays;
CREATE TRIGGER purge_friend_birthday_notifications_update
  AFTER UPDATE OF month, day ON public.profile_birthdays
  FOR EACH ROW
  WHEN (OLD.month IS DISTINCT FROM NEW.month OR OLD.day IS DISTINCT FROM NEW.day)
  EXECUTE FUNCTION public.purge_friend_birthday_notifications();

-- 7. Purge. Same model as purge_dismissed_booked_wish_removals: internal, run
-- by pg_cron as postgres. Every row older than 90 days goes, whatever its
-- status: data holds names, and an unsent row that old is useless.
CREATE OR REPLACE FUNCTION public.purge_old_notifications()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_deleted integer;
BEGIN
  DELETE FROM public.notifications n
  WHERE n.created_at < now() - interval '90 days';
  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  RETURN v_deleted;
END $$;

REVOKE ALL ON FUNCTION public.purge_old_notifications() FROM PUBLIC, anon, authenticated, service_role;

DO $$
BEGIN
  IF NOT has_table_privilege(current_user, 'public.notifications', 'DELETE') THEN
    RAISE EXCEPTION '% has no DELETE on public.notifications: the purge job would fail every night', current_user;
  END IF;
END $$;

CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;

-- Every night at 03:37 UTC. Scheduling by name replaces an existing job.
SELECT cron.schedule(
  'purge-old-notifications',
  '37 3 * * *',
  $cron$SELECT public.purge_old_notifications()$cron$
);
