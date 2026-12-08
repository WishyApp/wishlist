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
-- Contract with send-push, keys of notifications.data (ids are JSON values,
-- data ->> gives the plain text):
--   collab_invited:             actor_pseudo, wishlist_id, wishlist_name
--   collab_invitation_accepted: actor_id, actor_pseudo, wishlist_id, wishlist_name
--   collab_wishes_added:        actor_id, actor_pseudo, wishlist_id,
--                               wishlist_name, count, wish_name
--
-- Tests: supabase-tests/notifications_collab.sql.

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
        'actor_pseudo', COALESCE(v_pseudo, ''),
        'wishlist_id', NEW.wishlist_id,
        'wishlist_name', COALESCE(v_wishlist_name, '')
      ),
      NEW.id
    );

  ELSIF NEW.action = 'invitation_accepted' THEN
    PERFORM public.enqueue_notification(
      v_owner, 'collab_invitation_accepted', NEW.id::text,
      jsonb_build_object(
        'actor_id', NEW.actor_id,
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
    LOOP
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
              'wish_name', COALESCE(NEW.metadata ->> 'wish_name', '')),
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
            'actor_pseudo', COALESCE(v_pseudo, ''),
            'wishlist_id', NEW.wishlist_id,
            'wishlist_name', COALESCE(v_wishlist_name, ''),
            'count', 1,
            'wish_name', COALESCE(NEW.metadata ->> 'wish_name', '')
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
