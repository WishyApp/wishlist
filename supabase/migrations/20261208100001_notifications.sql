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
-- Retention: every row is purged 90 days after its creation, whatever its
-- status (pg_cron, every night). A row still pending or failed by then will
-- never be sent (send-push skips rows more than 24 hours late).
--
-- Contract with send-push, keys of notifications.data:
--   friend_request, friend_accepted: actor_id, actor_pseudo
--   booked_wish_updated:             actor_pseudo, wish_id, wishlist_id, wish_name
--   booked_wish_removed:             owner_pseudo, wish_name, wishlist_name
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

  SELECT COALESCE(p.pseudo, '') INTO v_pseudo
  FROM public.profiles p WHERE p.id = NEW.actor_id;

  PERFORM public.enqueue_notification(
    t.user_id, 'booked_wish_updated', NEW.id::text,
    jsonb_build_object(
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
