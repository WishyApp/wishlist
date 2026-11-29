-- Collaborative wishlists, part 4: a wish received on a collaborative
-- wishlist is received by all its members.
--
-- The members of a collaborative wishlist are co-beneficiaries: the toaster of
-- the housewarming was given to the couple, not to whoever tapped the button.
-- user_completed_wishs keeps one row per user and wish (unique (user_id,
-- wish_id)): marking a wish as received writes one row per member, so the
-- "Received" screen, its realtime channel filtered on user_id and the year
-- recap keep reading the current user's own rows, as today.
--
-- 1. user_completed_wishs.completed_by: who marked the wish as received
--    ("Marqué reçu par Julie"). Existing rows: their user, the only one who
--    could write them. NULL once that account is deleted.
--
-- 2. Writes go through functions, for every wishlist (collaborative or not):
--    - complete_wish(wish, quantity, day): a member of the wish's wishlist
--      marks it as received. One row per member at that time (owner and
--      accepted collaborators): created, or its quantity increased and its
--      day moved to the later one, as the app does today for one row. A
--      member who joins later does not receive the wishes already received.
--    - update_completed_wish(wish, quantity, day): changes the quantity or
--      the day of every row of the wish: there is one gift.
--    - uncomplete_wish(wish): deletes every row of the wish; the wish is in
--      its wishlist again for all the members.
--    A user who is no longer a member of the wishlist (left, removed) keeps
--    their rows, and update_completed_wish / uncomplete_wish then only touch
--    their own row.
--    Logged in wishlist_activities: wish_completed, wish_restored (uncomplete).
--
-- 3. Direct writes by the app stay possible for wishlists without
--    collaborators (published versions), and are refused for a collaborative
--    one (pending invitations count): a direct write would touch one member's
--    row only and the rows would drift apart.
--
-- 4. restore_completed_wish (move a received wish of an archived wishlist to
--    another wishlist) refuses a wish of a collaborative wishlist: moving it
--    to one member's list would take it from the others. Decision of the
--    spec: a received wish of a collaborative wishlist comes back only while
--    its wishlist is active, with uncomplete_wish.
--
-- 5. get_my_wishlists_last_activity (home card "stale wishlist") returns the
--    wishlists the user is a member of, not only the ones they own.
--
-- The members of a wishlist are listed by wishlist_member_ids. With
-- collaborator_role_of (20261129100000), it is the second place where the
-- status filter (accepted) is written: one answers for the current user,
-- the other lists everyone.

-- 1. completed_by

ALTER TABLE public.user_completed_wishs
  ADD COLUMN IF NOT EXISTS completed_by uuid
    REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS user_completed_wishs_completed_by_idx
  ON public.user_completed_wishs (completed_by);

-- The updated_at trigger is off during the backfill: the rows keep the time
-- of their last change by a user (as in 20261029100000).
ALTER TABLE public.user_completed_wishs
  DISABLE TRIGGER set_user_completed_wishs_updated_at;

UPDATE public.user_completed_wishs
  SET completed_by = user_id
  WHERE completed_by IS NULL;

ALTER TABLE public.user_completed_wishs
  ENABLE TRIGGER set_user_completed_wishs_updated_at;

-- A direct insert by the app (wishlist without collaborators, a user's own
-- row) is completed by its user, whatever it sends. The functions below run
-- as their owner and set completed_by themselves. Column privileges: the app
-- updates quantity and completed_at only (20261029100000), completed_by is
-- not added.
CREATE OR REPLACE FUNCTION public.set_user_completed_wishs_completed_by()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF current_user = 'authenticated' OR NEW.completed_by IS NULL THEN
    NEW.completed_by = NEW.user_id;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS set_user_completed_wishs_completed_by ON public.user_completed_wishs;
CREATE TRIGGER set_user_completed_wishs_completed_by
  BEFORE INSERT ON public.user_completed_wishs
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_completed_wishs_completed_by();

REVOKE ALL ON FUNCTION public.set_user_completed_wishs_completed_by() FROM PUBLIC, anon, authenticated;


-- 2. Functions

-- Owner and accepted collaborators of a wishlist.
CREATE OR REPLACE FUNCTION public.wishlist_member_ids(p_wishlist_id bigint)
RETURNS SETOF uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT wl.id_owner
  FROM public.wishlists wl
  WHERE wl.id = p_wishlist_id
  UNION
  SELECT c.user_id
  FROM public.wishlist_collaborators c
  WHERE c.wishlist_id = p_wishlist_id
    AND c.status = 'accepted';
$$;

REVOKE ALL ON FUNCTION public.wishlist_member_ids(bigint) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.complete_wish(
  p_wish_id bigint,
  p_quantity bigint DEFAULT 1,
  p_completed_at date DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_me uuid := (SELECT auth.uid());
  v_wish public.wishs%ROWTYPE;
BEGIN
  IF p_quantity IS NULL OR p_quantity < 1 THEN
    RAISE EXCEPTION 'The received quantity must be at least 1';
  END IF;

  SELECT * INTO v_wish FROM public.wishs WHERE id = p_wish_id;

  IF NOT FOUND OR NOT public.is_wishlist_member(v_wish.wishlist_id) THEN
    RAISE EXCEPTION 'Wish not found or current user is not a member of its wishlist';
  END IF;

  INSERT INTO public.user_completed_wishs AS ucw
    (user_id, wish_id, from_wishlist_id, quantity, completed_at, completed_by)
  SELECT m.id, v_wish.id, v_wish.wishlist_id, p_quantity,
         COALESCE(p_completed_at, public.paris_today()), v_me
  FROM public.wishlist_member_ids(v_wish.wishlist_id) AS m(id)
  ON CONFLICT (user_id, wish_id) DO UPDATE
    SET quantity = ucw.quantity + EXCLUDED.quantity,
        completed_at = GREATEST(ucw.completed_at, EXCLUDED.completed_at),
        completed_by = EXCLUDED.completed_by;

  PERFORM public.log_wishlist_activity(v_wish.wishlist_id, 'wish_completed', v_wish.id,
    p_metadata => jsonb_build_object('wish_name', v_wish.name, 'quantity', p_quantity));
END;
$$;

-- The rows a change of the current user's received wish applies to: every
-- row of the wish when the user is still a member of its wishlist, their own
-- row otherwise. NULL when the user has not received the wish.
CREATE OR REPLACE FUNCTION public.completed_wish_scope(p_wish_id bigint)
RETURNS TABLE (from_wishlist_id bigint, all_members boolean)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT c.from_wishlist_id, public.is_wishlist_member(c.from_wishlist_id)
  FROM public.user_completed_wishs c
  WHERE c.wish_id = p_wish_id
    AND c.user_id = (SELECT auth.uid());
$$;

REVOKE ALL ON FUNCTION public.completed_wish_scope(bigint) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.update_completed_wish(
  p_wish_id bigint,
  p_quantity bigint DEFAULT NULL,
  p_completed_at date DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_scope record;
BEGIN
  IF p_quantity IS NOT NULL AND p_quantity < 1 THEN
    RAISE EXCEPTION 'The received quantity must be at least 1';
  END IF;

  SELECT * INTO v_scope FROM public.completed_wish_scope(p_wish_id);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Completed wish not found for current user';
  END IF;

  UPDATE public.user_completed_wishs AS c
  SET quantity = COALESCE(p_quantity, c.quantity),
      completed_at = COALESCE(p_completed_at, c.completed_at)
  WHERE c.wish_id = p_wish_id
    AND c.from_wishlist_id = v_scope.from_wishlist_id
    AND (v_scope.all_members OR c.user_id = (SELECT auth.uid()));
END;
$$;

CREATE OR REPLACE FUNCTION public.uncomplete_wish(p_wish_id bigint)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_scope record;
BEGIN
  SELECT * INTO v_scope FROM public.completed_wish_scope(p_wish_id);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Completed wish not found for current user';
  END IF;

  DELETE FROM public.user_completed_wishs AS c
  WHERE c.wish_id = p_wish_id
    AND c.from_wishlist_id = v_scope.from_wishlist_id
    AND (v_scope.all_members OR c.user_id = (SELECT auth.uid()));

  IF v_scope.all_members THEN
    PERFORM public.log_wishlist_activity(v_scope.from_wishlist_id, 'wish_restored', p_wish_id,
      p_metadata => jsonb_build_object(
        'wish_name', (SELECT w.name FROM public.wishs w WHERE w.id = p_wish_id)));
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.complete_wish(bigint, bigint, date) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.update_completed_wish(bigint, bigint, date) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.uncomplete_wish(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.complete_wish(bigint, bigint, date) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_completed_wish(bigint, bigint, date) TO authenticated;
GRANT EXECUTE ON FUNCTION public.uncomplete_wish(bigint) TO authenticated;


-- 3. Direct writes: as in 20260516000000_capture_remote_drift, only for a
-- wishlist without collaborators.

DROP POLICY IF EXISTS "Users can complete their own wishes" ON public.user_completed_wishs;
CREATE POLICY "Users can complete their own wishes"
  ON public.user_completed_wishs
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (SELECT auth.uid()) = user_id
    AND EXISTS (
      SELECT 1
      FROM public.wishs w
      JOIN public.wishlists wl ON wl.id = w.wishlist_id
      WHERE w.id = user_completed_wishs.wish_id
        AND w.wishlist_id = user_completed_wishs.from_wishlist_id
        AND wl.id_owner = (SELECT auth.uid())
    )
    AND NOT public.is_collaborative_wishlist(from_wishlist_id)
  );

DROP POLICY IF EXISTS "Users can update their own completed wishes" ON public.user_completed_wishs;
CREATE POLICY "Users can update their own completed wishes"
  ON public.user_completed_wishs
  FOR UPDATE
  TO authenticated
  USING (
    (SELECT auth.uid()) = user_id
    AND NOT public.is_collaborative_wishlist(from_wishlist_id)
  )
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can delete their own completed wishes" ON public.user_completed_wishs;
CREATE POLICY "Users can delete their own completed wishes"
  ON public.user_completed_wishs
  FOR DELETE
  TO authenticated
  USING (
    (SELECT auth.uid()) = user_id
    AND NOT public.is_collaborative_wishlist(from_wishlist_id)
  );


-- 4. restore_completed_wish: same definition as 20261018110000 (signature,
-- SECURITY DEFINER, checks, errors, grants), plus the refusal for a
-- collaborative wishlist, and a pinned empty search_path (every name is
-- qualified).

CREATE OR REPLACE FUNCTION public.restore_completed_wish(
  p_wish_id bigint,
  p_target_wishlist_id bigint
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  completed_quantity bigint;
  booked_quantity bigint;
BEGIN
  SELECT quantity
  INTO completed_quantity
  FROM public.user_completed_wishs
  WHERE user_id = auth.uid()
    AND wish_id = p_wish_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Completed wish not found for current user';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.wishs w
    WHERE w.id = p_wish_id
      AND public.is_collaborative_wishlist(w.wishlist_id)
  ) THEN
    RAISE EXCEPTION 'A wish of a collaborative wishlist cannot be restored to another wishlist';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.wishlists
    WHERE id = p_target_wishlist_id
      AND id_owner = auth.uid()
      AND deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Target wishlist not found or not owned by current user';
  END IF;

  PERFORM 1 FROM public.wishs WHERE id = p_wish_id FOR NO KEY UPDATE;

  SELECT COALESCE(SUM(quantity), 0)
  INTO booked_quantity
  FROM public.wish_taken_by_user
  WHERE wish_id = p_wish_id;

  UPDATE public.wishs AS wish
  SET wishlist_id = p_target_wishlist_id,
      quantity = GREATEST(completed_quantity, booked_quantity),
      updated_by = auth.uid()
  FROM public.wishlists AS source_wishlist
  WHERE wish.id = p_wish_id
    AND source_wishlist.id = wish.wishlist_id
    AND source_wishlist.id_owner = auth.uid()
    AND source_wishlist.deleted_at IS NOT NULL;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Wish is not in an archived wishlist owned by current user';
  END IF;

  DELETE FROM public.user_completed_wishs
  WHERE user_id = auth.uid()
    AND wish_id = p_wish_id;
END;
$$;

REVOKE ALL ON FUNCTION public.restore_completed_wish(bigint, bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.restore_completed_wish(bigint, bigint) TO authenticated;


-- 5. get_my_wishlists_last_activity: same definition as 20261031100000, for
-- the wishlists the user is a member of. The candidate ids come from the two
-- indexed lookups (owner, collaborator row); is_wishlist_member keeps the
-- accepted ones.

CREATE OR REPLACE FUNCTION public.get_my_wishlists_last_activity()
RETURNS TABLE (wishlist_id bigint, last_activity_at timestamptz)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    wl.id,
    LEAST(
      GREATEST(
        wl.created_at,
        wl.updated_at,
        (SELECT max(GREATEST(w.created_at, w.updated_at))
           FROM public.wishs w WHERE w.wishlist_id = wl.id),
        (SELECT max(GREATEST(c.created_at, c.updated_at))
           FROM public.user_completed_wishs c WHERE c.from_wishlist_id = wl.id)
      ),
      now()
    )
  FROM public.wishlists wl
  WHERE wl.id IN (
      SELECT own.id FROM public.wishlists own
      WHERE own.id_owner = (SELECT auth.uid())
      UNION ALL
      SELECT c.wishlist_id FROM public.wishlist_collaborators c
      WHERE c.user_id = (SELECT auth.uid())
    )
    AND public.is_wishlist_member(wl.id)
    AND wl.deleted_at IS NULL
    AND NOT wl.is_closed
    AND (wl.end_date IS NULL
         OR (wl.end_date AT TIME ZONE 'Europe/Paris')::date
            >= (now() AT TIME ZONE 'Europe/Paris')::date);
$$;

REVOKE ALL ON FUNCTION public.get_my_wishlists_last_activity() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_wishlists_last_activity() TO authenticated;


-- Tests: supabase-tests/shared_completed_wishes.sql.
