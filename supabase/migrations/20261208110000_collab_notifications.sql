-- Notifications of the collaborative lists, queued from the log of the
-- wishlists (wishlist_activities, written for statements with a user behind
-- them):
--   collab_invited              the invitee is told, once a day per wishlist
--                               (inviting again after a decline does not ring
--                               twice);
--   collab_invitation_accepted  the owner is told, once per acceptance;
--   collab_wishes_added         every other member is told that somebody added
--                               wishes. Additions are grouped: see below.
--
-- Grouping of the additions. Adding ten wishes in a row must be one push, not
-- ten. The first wish_created of an actor on a wishlist opens, for each other
-- member, a pending row that send-push does not take before send_after (10
-- minutes later). Each following wish of the same actor on the same wishlist
-- updates that row (count + 1, the name of the last wish) and pushes send_after
-- back by 10 minutes, but never beyond 30 minutes after the creation of the
-- row, so that a long session still notifies. A row send-push has claimed
-- (status other than pending) is not touched: the next wish opens a new group.
-- An advisory lock per actor and wishlist makes two concurrent additions
-- queue behind each other, so that they cannot open two groups.
--
-- A group follows what happens during its wait: data.wishes lists the wishes of
-- the group (id and name). A wish deleted or moved to another list leaves the
-- groups holding it, a renamed wish changes its name there (by anybody, with or
-- without a user behind the statement): count goes down, wish_name is the last
-- remaining one, and a group left empty is skipped. This applies to pending,
-- failed and sending groups (see follow_wish_in_groups). A member who leaves or
-- is removed loses their pending and failed groups of that wishlist (skipped); a
-- cancelled or declined invitation skips its collab_invited the same way. A
-- row send-push is sending is out of reach of the skips (it also checks
-- membership again when it claims, see 20261208120000).
--
-- Nothing is queued for a person without a device token (has_device_token).
--
-- Contract with send-push, keys of notifications.data (ids are JSON values,
-- data ->> gives the plain text):
--   collab_invited:             actor_id, owner_id, actor_pseudo, wishlist_id,
--                               wishlist_name
--   collab_invitation_accepted: actor_id, owner_id, actor_pseudo, wishlist_id,
--                               wishlist_name
--   collab_wishes_added:        actor_id, owner_id, actor_pseudo, wishlist_id,
--                               wishlist_name, count, wish_name
--                               (and wishes, [{id, name}], for the bookkeeping
--                               above: not read by send-push)
--
-- Tests: supabase-tests/notifications_collab.sql.

-- A wish left its list (deleted, or moved to another list) or was renamed: the
-- groups that hold it follow, whoever added it and whoever changed it. Driven
-- by triggers on wishs, not by the activity log: the log is not written for a
-- statement without a user (auth.uid()), and a move is logged on the list the
-- wish joins.
--
-- Which groups: pending, failed (send-push retries them) and sending. A row
-- being sent has been read by its run already: changing it cannot change that
-- push, but a lost run's row is taken back later and read again, and a group
-- left empty must not be sent as "0 wishes". The cost, for a row actually in
-- flight whose group goes to skipped: finish_notification finds it no longer
-- sending and reports false (the row stays skipped, its delivered tokens are
-- not recorded, nothing is retried).
--
-- The groups are locked row by row (FOR UPDATE), always in the order of
-- recipient_id, like the additions below (and the skip of a leaving member):
-- this makes a deadlock between concurrent statements rare, it does not rule
-- it out (the order holds per call, not per statement); Postgres aborts one
-- statement if it happens. A concurrent addition waits for the update, then
-- sees the new state.
--
-- p_remove: the wish leaves the groups; else it is renamed p_name.
CREATE OR REPLACE FUNCTION public.follow_wish_in_groups(
  p_wishlist_id bigint,
  p_wish_id bigint,
  p_remove boolean,
  p_name text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_group record;
  v_wishes jsonb;
BEGIN
  IF p_wish_id IS NULL THEN
    RETURN;
  END IF;

  FOR v_group IN
    SELECT n.id, n.data
    FROM public.notifications n
    WHERE n.type = 'collab_wishes_added'
      AND n.status IN ('pending', 'failed', 'sending')
      AND n.data ->> 'wishlist_id' = p_wishlist_id::text
      AND n.data -> 'wishes' @> jsonb_build_array(jsonb_build_object('id', p_wish_id))
    ORDER BY n.recipient_id, n.id
    FOR UPDATE
  LOOP
    IF p_remove THEN
      SELECT COALESCE(jsonb_agg(w.item ORDER BY w.pos), '[]'::jsonb) INTO v_wishes
      FROM jsonb_array_elements(v_group.data -> 'wishes') WITH ORDINALITY AS w(item, pos)
      WHERE (w.item ->> 'id') <> p_wish_id::text;
    ELSE
      SELECT COALESCE(jsonb_agg(
               CASE WHEN (w.item ->> 'id') = p_wish_id::text
                    THEN w.item || jsonb_build_object('name', COALESCE(p_name, ''))
                    ELSE w.item END
               ORDER BY w.pos), '[]'::jsonb) INTO v_wishes
      FROM jsonb_array_elements(v_group.data -> 'wishes') WITH ORDINALITY AS w(item, pos);
    END IF;

    IF jsonb_array_length(v_wishes) = 0 THEN
      UPDATE public.notifications n
      SET status = 'skipped',
          data = n.data || jsonb_build_object('count', 0, 'wishes', v_wishes)
      WHERE n.id = v_group.id;
    ELSE
      UPDATE public.notifications n
      SET data = n.data || jsonb_build_object(
            'count', jsonb_array_length(v_wishes),
            'wish_name', COALESCE(v_wishes -> -1 ->> 'name', ''),
            'wishes', v_wishes)
      WHERE n.id = v_group.id;
    END IF;
  END LOOP;
END $$;

REVOKE ALL ON FUNCTION public.follow_wish_in_groups(bigint, bigint, boolean, text)
  FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.follow_wish_in_groups_trigger()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND TG_ARGV[0] = 'rename' THEN
    PERFORM public.follow_wish_in_groups(NEW.wishlist_id, NEW.id, false, NEW.name);
    RETURN NULL;
  END IF;

  -- Deleted, or moved: OLD.wishlist_id is the list it leaves. When the list
  -- itself is gone (cascade of a wishlist or of an account) there is nothing to
  -- follow: the claim skips the groups of a list that no longer exists. Going
  -- on would update a group row that points to an activity the same cascade is
  -- deleting, and fail on notifications_activity_id_fkey.
  IF TG_OP = 'DELETE' AND NOT EXISTS (
    SELECT 1 FROM public.wishlists wl WHERE wl.id = OLD.wishlist_id
  ) THEN
    RETURN NULL;
  END IF;
  PERFORM public.follow_wish_in_groups(OLD.wishlist_id, OLD.id, true);
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.follow_wish_in_groups_trigger()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS remove_wish_from_pending_groups_delete ON public.wishs;
DROP TRIGGER IF EXISTS remove_wish_from_pending_groups_move ON public.wishs;
DROP FUNCTION IF EXISTS public.remove_wish_from_pending_groups_trigger();
DROP FUNCTION IF EXISTS public.remove_wish_from_pending_groups(bigint, bigint);

DROP TRIGGER IF EXISTS follow_wish_in_groups_delete ON public.wishs;
CREATE TRIGGER follow_wish_in_groups_delete
  AFTER DELETE ON public.wishs
  FOR EACH ROW
  EXECUTE FUNCTION public.follow_wish_in_groups_trigger();

DROP TRIGGER IF EXISTS follow_wish_in_groups_move ON public.wishs;
CREATE TRIGGER follow_wish_in_groups_move
  AFTER UPDATE OF wishlist_id ON public.wishs
  FOR EACH ROW
  WHEN (OLD.wishlist_id IS DISTINCT FROM NEW.wishlist_id)
  EXECUTE FUNCTION public.follow_wish_in_groups_trigger();

DROP TRIGGER IF EXISTS follow_wish_in_groups_rename ON public.wishs;
CREATE TRIGGER follow_wish_in_groups_rename
  AFTER UPDATE OF name ON public.wishs
  FOR EACH ROW
  WHEN (OLD.name IS DISTINCT FROM NEW.name AND OLD.wishlist_id IS NOT DISTINCT FROM NEW.wishlist_id)
  EXECUTE FUNCTION public.follow_wish_in_groups_trigger('rename');

-- A person left, was removed from, or never joined a wishlist: what is still
-- to send them about it is skipped (wishes added, invitation), pending or
-- failed rows; a row being sent is out of reach.
CREATE OR REPLACE FUNCTION public.skip_pending_collab_notifications(
  p_wishlist_id bigint,
  p_user_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.notifications n
  SET status = 'skipped'
  WHERE n.id IN (
    SELECT c.id
    FROM public.notifications c
    WHERE c.recipient_id = p_user_id
      AND c.type IN ('collab_wishes_added', 'collab_invited')
      AND c.status IN ('pending', 'failed')
      AND c.data ->> 'wishlist_id' = p_wishlist_id::text
    ORDER BY c.recipient_id, c.id
    FOR UPDATE
  );
END $$;

REVOKE ALL ON FUNCTION public.skip_pending_collab_notifications(bigint, uuid)
  FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.notify_collab_activity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_pseudo text;
  v_wishlist_name text;
  v_owner uuid;
  v_recipient uuid;
  v_group_id uuid;
BEGIN
  IF NEW.action IN ('collaborator_left', 'collaborator_removed',
                    'invitation_cancelled', 'invitation_declined') THEN
    PERFORM public.skip_pending_collab_notifications(NEW.wishlist_id, NEW.target_user_id);
    RETURN NULL;
  END IF;

  IF NEW.action NOT IN ('collaborator_invited', 'invitation_accepted', 'wish_created')
     OR NEW.actor_id IS NULL THEN
    RETURN NULL;
  END IF;

  SELECT COALESCE(p.pseudo, '') INTO v_pseudo
  FROM public.profiles p WHERE p.id = NEW.actor_id;

  SELECT wl.name, wl.id_owner INTO v_wishlist_name, v_owner
  FROM public.wishlists wl WHERE wl.id = NEW.wishlist_id;

  IF NEW.action = 'collaborator_invited' THEN
    PERFORM public.enqueue_notification(
      NEW.target_user_id, 'collab_invited',
      NEW.wishlist_id::text || ':' || public.paris_today()::text,
      jsonb_build_object(
        'actor_id', NEW.actor_id,
        'owner_id', v_owner,
        'actor_pseudo', COALESCE(v_pseudo, ''),
        'wishlist_id', NEW.wishlist_id,
        'wishlist_name', COALESCE(v_wishlist_name, '')
      ),
      NEW.id
    );
    -- Cancelled then invited again the same Paris day: the skipped row of the
    -- first invitation holds the key, so the queuing above did nothing. Revive
    -- it for the new invitation (the cron sends it within a minute).
    IF public.has_device_token(NEW.target_user_id) THEN
      UPDATE public.notifications n
      SET status = 'pending',
          send_after = now(),
          claimed_at = NULL,
          attempts = 0,
          last_error = NULL,
          activity_id = NEW.id,
          data = jsonb_build_object(
            'actor_id', NEW.actor_id,
            'owner_id', v_owner,
            'actor_pseudo', COALESCE(v_pseudo, ''),
            'wishlist_id', NEW.wishlist_id,
            'wishlist_name', COALESCE(v_wishlist_name, '')
          )
      WHERE n.recipient_id = NEW.target_user_id
        AND n.type = 'collab_invited'
        AND n.dedupe_key = NEW.wishlist_id::text || ':' || public.paris_today()::text
        AND n.status = 'skipped';
    END IF;

  ELSIF NEW.action = 'invitation_accepted' THEN
    PERFORM public.enqueue_notification(
      v_owner, 'collab_invitation_accepted', NEW.id::text,
      jsonb_build_object(
        'actor_id', NEW.actor_id,
        'actor_id', NEW.actor_id,
        'owner_id', v_owner,
        'actor_pseudo', COALESCE(v_pseudo, ''),
        'wishlist_id', NEW.wishlist_id,
        'wishlist_name', COALESCE(v_wishlist_name, '')
      ),
      NEW.id
    );

  ELSE
    PERFORM pg_advisory_xact_lock(
      hashtextextended(NEW.actor_id::text || ':' || NEW.wishlist_id, 0));

    FOR v_recipient IN
      SELECT m FROM public.wishlist_member_ids(NEW.wishlist_id) AS m
      WHERE m <> NEW.actor_id
      ORDER BY m
    LOOP
      IF NOT public.has_device_token(v_recipient) THEN
        CONTINUE;
      END IF;

      SELECT n.id INTO v_group_id
      FROM public.notifications n
      WHERE n.recipient_id = v_recipient
        AND n.type = 'collab_wishes_added'
        AND n.status = 'pending'
        AND n.data ->> 'actor_id' = NEW.actor_id::text
        AND n.data ->> 'wishlist_id' = NEW.wishlist_id::text
      FOR UPDATE;

      IF FOUND THEN
        UPDATE public.notifications n
        SET data = n.data || jsonb_build_object(
              'count', (n.data ->> 'count')::int + 1,
              'wish_name', COALESCE(NEW.metadata ->> 'wish_name', ''),
              'wishes', COALESCE(n.data -> 'wishes', '[]'::jsonb) || jsonb_build_array(
                jsonb_build_object('id', NEW.wish_id,
                                   'name', COALESCE(NEW.metadata ->> 'wish_name', '')))),
            send_after = least(now() + interval '10 minutes',
                               n.created_at + interval '30 minutes')
        WHERE n.id = v_group_id;
      ELSE
        INSERT INTO public.notifications
          (recipient_id, type, activity_id, data, dedupe_key, send_after)
        VALUES (
          v_recipient, 'collab_wishes_added', NEW.id,
          jsonb_build_object(
            'actor_id', NEW.actor_id,
            'owner_id', v_owner,
            'actor_pseudo', COALESCE(v_pseudo, ''),
            'wishlist_id', NEW.wishlist_id,
            'wishlist_name', COALESCE(v_wishlist_name, ''),
            'count', 1,
            'wish_name', COALESCE(NEW.metadata ->> 'wish_name', ''),
            'wishes', jsonb_build_array(
              jsonb_build_object('id', NEW.wish_id,
                                 'name', COALESCE(NEW.metadata ->> 'wish_name', '')))
          ),
          NEW.actor_id::text || ':' || NEW.wishlist_id::text || ':' || NEW.id::text,
          now() + interval '10 minutes'
        )
        ON CONFLICT (recipient_id, type, dedupe_key) DO NOTHING;
      END IF;
    END LOOP;
  END IF;

  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.notify_collab_activity() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS notify_collab_activity ON public.wishlist_activities;
CREATE TRIGGER notify_collab_activity
  AFTER INSERT ON public.wishlist_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_collab_activity();
