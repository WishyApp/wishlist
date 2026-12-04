-- Collaborative wishlists, part 3: activity log of a wishlist, and the author
-- of each wish.
--
-- 1. wishs.created_by: the user who added the wish ("Ajouté par Julie").
--    Set by the server on insert (the current user, or the wishlist owner for
--    a statement without user) and kept on update: the app cannot forge it.
--    Existing wishes get the owner of their wishlist, the only user who could
--    add them until 20261204110000. NULL once the author's account is deleted.
--
-- 2. wishlist_activities: what happened on a wishlist and who did it, read
--    by its members (owner and accepted collaborators, every wishlist, shared
--    or not). An append-only log, not a notification table: notifications
--    will hang off it later (one row per recipient pointing at an activity).
--    Typed columns for what is filtered on; metadata only carries what the
--    screen displays and the database no longer holds (the name of a deleted
--    wish, the fields that changed). Field names, never their values.
--
--    Written by triggers only (no client privilege), so that every path is
--    logged (app, RPCs, multi-select) and the actor cannot be forged:
--    - wishlists: insert (wishlist_created), update of any column but
--      "order", updated_at and updated_by (wishlist_updated). Reordering is
--      not activity, as for set_wishlists_updated_at;
--    - wishs: insert (wish_created), update of any column but updated_at,
--      updated_by and created_by (wish_updated), delete (wish_deleted);
--    - wishlist_collaborators: invitation sent, accepted, declined,
--      cancelled; member left or removed; role changed.
--    Bookings are NEVER logged: the members would read who booked what. No
--    trigger on wish_taken_by_user writes here, and nothing a booking does
--    changes wishs or wishlists.
--
--    Only statements with a user behind them are logged (auth.uid() set):
--    migrations, backfills and service jobs are not activity. A user without
--    profile (not expected) is logged without actor.
--
--    A member reads the log from the day they joined: what happened before
--    (a wish deleted, a member removed) is not theirs to read, nor the period
--    a former member was away. The owner reads all of it.
--
--    Archiving (delete_or_archive_wishlist on a wishlist holding received
--    wishes) does not delete the wishlist: its wishes not received are
--    deleted one by one (wish_deleted each), deleted_at is set
--    (wishlist_updated, fields ["deleted_at"]) and the log stays.
--
--    Cascades: deleting a wishlist deletes its log. When the wishes or the
--    collaborators of a wishlist are deleted by that cascade, the wishlist row
--    is already gone (see 20261030100002_booked_wish_removals) and nothing is
--    logged; the same goes for an account deletion, where the profile is
--    already gone. actor_id and target_user_id become NULL when the account is
--    deleted later: the log stays, without the person.
--
--    wish_id has no foreign key: a wish_deleted row keeps the id of a wish
--    that no longer exists. The wish name is copied into metadata.
--
--    Not in the realtime publication: the screen loads the log when opened.
--    No retention for now.

-- 1. wishs.created_by

-- The backfill runs only when the column is added: on a replay, a NULL is an
-- author whose account was deleted since, not a wish to attribute.
-- set_wishs_updated_at must not fire: wishs.updated_at is the wishlist's last
-- activity (see 20261031100000), and this backfill is not activity.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'wishs' AND column_name = 'created_by'
  ) THEN
    ALTER TABLE public.wishs
      ADD COLUMN created_by uuid
        REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE SET NULL;

    ALTER TABLE public.wishs
      DISABLE TRIGGER set_wishs_updated_at;

    UPDATE public.wishs AS w
      SET created_by = wl.id_owner
      FROM public.wishlists AS wl
      WHERE wl.id = w.wishlist_id;

    ALTER TABLE public.wishs
      ENABLE TRIGGER set_wishs_updated_at;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS wishs_created_by_idx ON public.wishs (created_by);

-- As in 20261031100000, except that losing the author (ON DELETE SET NULL
-- when their account is deleted) is not activity: an update that only
-- changes created_by keeps updated_at, otherwise deleting a collaborator's
-- account would make their wishlists look active.
CREATE OR REPLACE FUNCTION public.set_wishs_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.created_by IS DISTINCT FROM OLD.created_by
     AND (to_jsonb(NEW) - 'updated_at' - 'created_by')
         = (to_jsonb(OLD) - 'updated_at' - 'created_by') THEN
    NEW.updated_at = OLD.updated_at;
  ELSE
    NEW.updated_at = now();
  END IF;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.set_wishs_updated_at() FROM PUBLIC, anon, authenticated;

-- SECURITY INVOKER: current_user tells a statement sent by the app
-- (authenticated) from the rest. A foreign key action (ON DELETE SET NULL
-- when the author's account is deleted) runs as the table owner and goes
-- through. On insert, the app's user reads their own profile and the
-- wishlists they are a member of.
CREATE OR REPLACE FUNCTION public.set_wishs_created_by()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    NEW.created_by = COALESCE(
      (SELECT p.id FROM public.profiles p WHERE p.id = (SELECT auth.uid())),
      (SELECT wl.id_owner FROM public.wishlists wl WHERE wl.id = NEW.wishlist_id)
    );
  ELSIF current_user = 'authenticated' THEN
    NEW.created_by = OLD.created_by;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS set_wishs_created_by ON public.wishs;
CREATE TRIGGER set_wishs_created_by
  BEFORE INSERT OR UPDATE ON public.wishs
  FOR EACH ROW
  EXECUTE FUNCTION public.set_wishs_created_by();

REVOKE ALL ON FUNCTION public.set_wishs_created_by() FROM PUBLIC, anon, authenticated;


-- 2. wishlist_activities

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type
    WHERE typname = 'wishlist_activity_type' AND typnamespace = 'public'::regnamespace
  ) THEN
    CREATE TYPE public.wishlist_activity_type AS ENUM (
      'wishlist_created',
      'wishlist_updated',
      'wish_created',
      'wish_updated',
      'wish_deleted',
      'wish_completed',
      'wish_restored',
      'collaborator_invited',
      'invitation_accepted',
      'invitation_declined',
      'invitation_cancelled',
      'collaborator_removed',
      'collaborator_left',
      'role_updated'
    );
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS public.wishlist_activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  wishlist_id bigint NOT NULL
    REFERENCES public.wishlists (id) ON UPDATE CASCADE ON DELETE CASCADE,
  actor_id uuid
    REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE SET NULL,
  action public.wishlist_activity_type NOT NULL,
  wish_id bigint,
  target_user_id uuid
    REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE SET NULL,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- The screen reads the log of a wishlist, newest first; the index also serves
-- the cascade from wishlists.
CREATE INDEX IF NOT EXISTS wishlist_activities_wishlist_id_created_at_idx
  ON public.wishlist_activities (wishlist_id, created_at DESC);
CREATE INDEX IF NOT EXISTS wishlist_activities_actor_id_idx
  ON public.wishlist_activities (actor_id);
CREATE INDEX IF NOT EXISTS wishlist_activities_target_user_id_idx
  ON public.wishlist_activities (target_user_id);

REVOKE ALL ON public.wishlist_activities FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.wishlist_activities TO authenticated;

ALTER TABLE public.wishlist_activities ENABLE ROW LEVEL SECURITY;

-- Since when the current user is a member of the wishlist: always for the
-- owner, since they accepted for a collaborator, NULL otherwise.
CREATE OR REPLACE FUNCTION public.wishlist_member_since(p_wishlist_id bigint)
RETURNS timestamptz
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT CASE
    WHEN public.wishlist_role_of(p_wishlist_id) = 'owner' THEN '-infinity'::timestamptz
    WHEN public.collaborator_role_of(p_wishlist_id) IS NOT NULL THEN (
      SELECT c.responded_at
      FROM public.wishlist_collaborators c
      WHERE c.wishlist_id = p_wishlist_id
        AND c.user_id = (SELECT auth.uid())
    )
  END;
$$;

REVOKE ALL ON FUNCTION public.wishlist_member_since(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.wishlist_member_since(bigint) TO authenticated;

DROP POLICY IF EXISTS "Members read the activity of their wishlists" ON public.wishlist_activities;
CREATE POLICY "Members read the activity of their wishlists"
  ON public.wishlist_activities
  FOR SELECT
  TO authenticated
  USING (created_at >= public.wishlist_member_since(wishlist_id));


-- 3. Writing the log. One helper, called by the triggers below.

-- Logs an activity done by the current user, if there is one and the
-- wishlist still exists (not deleted by the statement being run).
CREATE OR REPLACE FUNCTION public.log_wishlist_activity(
  p_wishlist_id bigint,
  p_action public.wishlist_activity_type,
  p_wish_id bigint DEFAULT NULL,
  p_target_user_id uuid DEFAULT NULL,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RETURN;
  END IF;

  INSERT INTO public.wishlist_activities
    (wishlist_id, actor_id, action, wish_id, target_user_id, metadata)
  SELECT
    wl.id,
    (SELECT p.id FROM public.profiles p WHERE p.id = (SELECT auth.uid())),
    p_action,
    p_wish_id,
    (SELECT p.id FROM public.profiles p WHERE p.id = p_target_user_id),
    p_metadata
  FROM public.wishlists wl
  WHERE wl.id = p_wishlist_id;
END;
$$;

REVOKE ALL ON FUNCTION public.log_wishlist_activity(bigint, public.wishlist_activity_type, bigint, uuid, jsonb)
  FROM PUBLIC, anon, authenticated;

-- Names of the top-level fields that differ between two rows, sorted.
CREATE OR REPLACE FUNCTION public.changed_fields(p_old jsonb, p_new jsonb)
RETURNS jsonb
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $$
  SELECT COALESCE(jsonb_agg(n.key ORDER BY n.key), '[]'::jsonb)
  FROM jsonb_each(p_new) AS n
  WHERE n.value IS DISTINCT FROM p_old -> n.key;
$$;

REVOKE ALL ON FUNCTION public.changed_fields(jsonb, jsonb) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.log_wishlists_activity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_fields jsonb;
BEGIN
  IF TG_OP = 'INSERT' THEN
    PERFORM public.log_wishlist_activity(NEW.id, 'wishlist_created',
      p_metadata => jsonb_build_object('name', NEW.name));
  ELSE
    v_fields := public.changed_fields(
      to_jsonb(OLD) - 'order' - 'updated_at' - 'updated_by',
      to_jsonb(NEW) - 'order' - 'updated_at' - 'updated_by'
    );
    IF jsonb_array_length(v_fields) > 0 THEN
      PERFORM public.log_wishlist_activity(NEW.id, 'wishlist_updated',
        p_metadata => jsonb_build_object('name', NEW.name, 'fields', v_fields));
    END IF;
  END IF;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS log_wishlists_activity ON public.wishlists;
CREATE TRIGGER log_wishlists_activity
  AFTER INSERT OR UPDATE ON public.wishlists
  FOR EACH ROW
  EXECUTE FUNCTION public.log_wishlists_activity();

CREATE OR REPLACE FUNCTION public.log_wishs_activity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_fields jsonb;
BEGIN
  IF TG_OP = 'INSERT' THEN
    PERFORM public.log_wishlist_activity(NEW.wishlist_id, 'wish_created', NEW.id,
      p_metadata => jsonb_build_object('wish_name', NEW.name, 'quantity', NEW.quantity));
  ELSIF TG_OP = 'UPDATE' THEN
    v_fields := public.changed_fields(
      to_jsonb(OLD) - 'updated_at' - 'updated_by' - 'created_by',
      to_jsonb(NEW) - 'updated_at' - 'updated_by' - 'created_by'
    );
    -- A wish moved to another wishlist is logged on the wishlist it joins.
    IF jsonb_array_length(v_fields) > 0 THEN
      PERFORM public.log_wishlist_activity(NEW.wishlist_id, 'wish_updated', NEW.id,
        p_metadata => jsonb_build_object('wish_name', NEW.name, 'fields', v_fields));
    END IF;
  ELSE
    PERFORM public.log_wishlist_activity(OLD.wishlist_id, 'wish_deleted', OLD.id,
      p_metadata => jsonb_build_object('wish_name', OLD.name, 'quantity', OLD.quantity));
  END IF;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS log_wishs_activity ON public.wishs;
CREATE TRIGGER log_wishs_activity
  AFTER INSERT OR UPDATE OR DELETE ON public.wishs
  FOR EACH ROW
  EXECUTE FUNCTION public.log_wishs_activity();

-- Who deleted a row tells a decline from a cancellation, and leaving from
-- being removed.
CREATE OR REPLACE FUNCTION public.log_wishlist_collaborators_activity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_by_self boolean;
BEGIN
  IF TG_OP = 'INSERT' THEN
    PERFORM public.log_wishlist_activity(NEW.wishlist_id, 'collaborator_invited',
      p_target_user_id => NEW.user_id);
  ELSIF TG_OP = 'UPDATE' THEN
    IF OLD.status = 'pending' AND NEW.status = 'accepted' THEN
      PERFORM public.log_wishlist_activity(NEW.wishlist_id, 'invitation_accepted',
        p_target_user_id => NEW.user_id);
    END IF;
    IF NEW.role IS DISTINCT FROM OLD.role THEN
      PERFORM public.log_wishlist_activity(NEW.wishlist_id, 'role_updated',
        p_target_user_id => NEW.user_id,
        p_metadata => jsonb_build_object('from', OLD.role, 'to', NEW.role));
    END IF;
  ELSE
    -- Account deletion: the profile is already gone, nothing to log.
    IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = OLD.user_id) THEN
      RETURN NULL;
    END IF;
    v_by_self := OLD.user_id = (SELECT auth.uid());
    PERFORM public.log_wishlist_activity(OLD.wishlist_id,
      CASE
        WHEN OLD.status = 'pending' AND v_by_self THEN 'invitation_declined'
        WHEN OLD.status = 'pending' THEN 'invitation_cancelled'
        WHEN v_by_self THEN 'collaborator_left'
        ELSE 'collaborator_removed'
      END::public.wishlist_activity_type,
      p_target_user_id => OLD.user_id);
  END IF;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS log_wishlist_collaborators_activity ON public.wishlist_collaborators;
CREATE TRIGGER log_wishlist_collaborators_activity
  AFTER INSERT OR UPDATE OR DELETE ON public.wishlist_collaborators
  FOR EACH ROW
  EXECUTE FUNCTION public.log_wishlist_collaborators_activity();

REVOKE ALL ON FUNCTION public.log_wishlists_activity(),
  public.log_wishs_activity(),
  public.log_wishlist_collaborators_activity()
  FROM PUBLIC, anon, authenticated;


-- Tests: supabase-tests/wishlist_activity_log.sql.
