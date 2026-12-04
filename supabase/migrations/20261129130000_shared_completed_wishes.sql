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
-- 2. Writes go through functions, for every wishlist (collaborative or not).
--    The rows of the members may differ: a member who joins later does not
--    receive the wishes already received (spec), so their row of a wish
--    received again afterwards is smaller. The owner's row is the reference
--    (the owner never leaves and receives everything), and changes apply as a
--    difference, not as an absolute value:
--    - complete_wish(wish, quantity, day): a member of the wish's wishlist
--      marks it as received. At most what the owner's row has not received
--      yet (the quantity of the wish caps it). Every current member's row
--      (owner and accepted collaborators) gets that many more: created, or
--      increased, its day moved to the later one.
--    - update_completed_wish(wish, quantity, day): the user's row becomes
--      [quantity] and the other current members' rows change by the same
--      difference (at least 1, at most the quantity of the wish); the day is
--      set on every one of them: there is one gift.
--    - uncomplete_wish(wish): what the user received is taken off every
--      current member's row; a row left with nothing is deleted. For the
--      members present at every reception (rows equal) the wish is in its
--      wishlist again for all.
--    A user who is no longer a member of the wishlist (left, removed) keeps
--    their rows: the members' changes do not touch them, and their own
--    changes only touch their own row.
--    Logged in wishlist_activities: wish_completed, wish_restored (uncomplete).
--
-- 3. Direct writes by the app stay possible for wishlists without
--    collaborators (published versions), and are refused for a collaborative
--    one (pending invitations count): a direct write would touch one member's
--    row only and the rows would drift apart.
--
-- 4. restore_completed_wish (move a received wish of an archived wishlist to
--    another wishlist) refuses a wish of a collaborative wishlist, and a
--    collaborative target: a wish never enters or leaves a collaborative
--    wishlist (the function runs as its owner, check_wish_move does not stop
--    it). Decision of the spec: a received wish of a collaborative wishlist
--    comes back only while its wishlist is active, with uncomplete_wish.
--
-- 5. get_my_wishlists_last_activity (home card "stale wishlist") returns the
--    wishlists the user is a member of, not only the ones they own.
--
-- 6. year_recap_stats counts what the user received from any wishlist: a
--    collaborator received the wishes of a collaborative wishlist too.
--
-- Known limit: deleting a wish (any member may) or the wishlist (its owner,
-- or the owner's account) deletes the received rows of everyone, former
-- members included, through the foreign keys, as it did for the owner.
--
-- The members of a wishlist are listed by wishlist_member_ids. With
-- collaborator_role_of (20261129100000), it is the second place where the
-- status filter (accepted) is written: one answers for the current user,
-- the other lists everyone.

-- 1. completed_by

-- The backfill runs only when the column is added: on a replay, a NULL is a
-- user whose account was deleted since, not a row to attribute. The
-- updated_at trigger is off during the backfill: the rows keep the time of
-- their last change by a user (as in 20261029100000).
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'user_completed_wishs'
      AND column_name = 'completed_by'
  ) THEN
    ALTER TABLE public.user_completed_wishs
      ADD COLUMN completed_by uuid
        REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE SET NULL;

    ALTER TABLE public.user_completed_wishs
      DISABLE TRIGGER set_user_completed_wishs_updated_at;

    UPDATE public.user_completed_wishs
      SET completed_by = user_id;

    ALTER TABLE public.user_completed_wishs
      ENABLE TRIGGER set_user_completed_wishs_updated_at;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS user_completed_wishs_completed_by_idx
  ON public.user_completed_wishs (completed_by);

-- As in 20260517000000 (search_path pinned by 20261010000000), except that
-- losing who marked the wish (ON DELETE SET NULL when that account is
-- deleted) is not activity: get_my_wishlists_last_activity reads updated_at.
CREATE OR REPLACE FUNCTION public.update_user_completed_wishs_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.completed_by IS DISTINCT FROM OLD.completed_by
     AND (to_jsonb(NEW) - 'updated_at' - 'completed_by')
         = (to_jsonb(OLD) - 'updated_at' - 'completed_by') THEN
    NEW.updated_at = OLD.updated_at;
  ELSE
    NEW.updated_at = now();
  END IF;
  RETURN NEW;
END;
$$;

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
  v_owner uuid;
  v_received bigint;
  v_added bigint;
BEGIN
  IF p_quantity IS NULL OR p_quantity < 1 THEN
    RAISE EXCEPTION 'The received quantity must be at least 1';
  END IF;

  -- Locked: two members receiving the same wish at once are counted one
  -- after the other against the quantity of the wish
  SELECT * INTO v_wish FROM public.wishs WHERE id = p_wish_id FOR NO KEY UPDATE;

  IF NOT FOUND OR NOT public.is_wishlist_member(v_wish.wishlist_id) THEN
    RAISE EXCEPTION 'Wish not found or current user is not a member of its wishlist';
  END IF;

  SELECT wl.id_owner INTO v_owner FROM public.wishlists wl WHERE wl.id = v_wish.wishlist_id;
  SELECT COALESCE(sum(c.quantity), 0) INTO v_received
  FROM public.user_completed_wishs c
  WHERE c.wish_id = v_wish.id AND c.user_id = v_owner;

  v_added := LEAST(p_quantity, v_wish.quantity - v_received);
  IF v_added < 1 THEN
    RAISE EXCEPTION 'The wish is already fully received';
  END IF;

  INSERT INTO public.user_completed_wishs AS ucw
    (user_id, wish_id, from_wishlist_id, quantity, completed_at, completed_by)
  SELECT m.id, v_wish.id, v_wish.wishlist_id, v_added,
         COALESCE(p_completed_at, public.paris_today()), v_me
  FROM public.wishlist_member_ids(v_wish.wishlist_id) AS m(id)
  ON CONFLICT (user_id, wish_id) DO UPDATE
    SET quantity = ucw.quantity + EXCLUDED.quantity,
        completed_at = GREATEST(ucw.completed_at, EXCLUDED.completed_at),
        completed_by = EXCLUDED.completed_by,
        -- A row of the wish received before it moved between the owner's
        -- lists follows it, so that the changes below find every row
        from_wishlist_id = EXCLUDED.from_wishlist_id;

  PERFORM public.log_wishlist_activity(v_wish.wishlist_id, 'wish_completed', v_wish.id,
    p_metadata => jsonb_build_object('wish_name', v_wish.name, 'quantity', v_added));
END;
$$;

-- The current user's row of a received wish: its quantity, the wishlist the
-- wish is in now, and whether the user's changes go to every current member
-- of that wishlist (the user is still a member) or only to their own row. No
-- row when the user has not received the wish. The wishlist the wish is in,
-- not the one the row was received from: a wish received, then moved between
-- the owner's lists, keeps one set of rows.
CREATE OR REPLACE FUNCTION public.completed_wish_scope(p_wish_id bigint)
RETURNS TABLE (wishlist_id bigint, quantity bigint, all_members boolean)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT w.wishlist_id, c.quantity, public.is_wishlist_member(w.wishlist_id)
  FROM public.user_completed_wishs c
  JOIN public.wishs w ON w.id = c.wish_id
  WHERE c.wish_id = p_wish_id
    AND c.user_id = (SELECT auth.uid());
$$;

-- The users whose rows a change of the current user applies to.
CREATE OR REPLACE FUNCTION public.completed_wish_targets(
  p_wishlist_id bigint,
  p_all_members boolean
)
RETURNS SETOF uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT (SELECT auth.uid())
  UNION
  SELECT m.id
  FROM public.wishlist_member_ids(p_wishlist_id) AS m(id)
  WHERE p_all_members;
$$;

REVOKE ALL ON FUNCTION public.completed_wish_scope(bigint) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.completed_wish_targets(bigint, boolean) FROM PUBLIC, anon, authenticated;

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
  v_quantity bigint;
  v_delta bigint;
  v_wish_quantity bigint;
BEGIN
  IF p_quantity IS NOT NULL AND p_quantity < 1 THEN
    RAISE EXCEPTION 'The received quantity must be at least 1';
  END IF;

  -- Locked before the rows are read, as in complete_wish: two changes of the
  -- same wish at once apply one after the other, each from fresh rows
  SELECT w.quantity INTO v_wish_quantity
  FROM public.wishs w WHERE w.id = p_wish_id
  FOR NO KEY UPDATE;

  SELECT * INTO v_scope FROM public.completed_wish_scope(p_wish_id);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Completed wish not found for current user';
  END IF;

  -- The user's own row is capped like the others: at most the quantity of
  -- the wish (or what it already has, above it)
  v_quantity := LEAST(p_quantity, GREATEST(v_wish_quantity, v_scope.quantity));
  v_delta := COALESCE(v_quantity - v_scope.quantity, 0);

  UPDATE public.user_completed_wishs AS c
  SET quantity = CASE
        WHEN c.user_id = (SELECT auth.uid()) THEN COALESCE(v_quantity, c.quantity)
        ELSE GREATEST(1, LEAST(c.quantity + v_delta, GREATEST(v_wish_quantity, c.quantity)))
      END,
      completed_at = COALESCE(p_completed_at, c.completed_at)
  WHERE c.wish_id = p_wish_id
    AND c.user_id IN (
      SELECT public.completed_wish_targets(v_scope.wishlist_id, v_scope.all_members)
    );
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
  -- Locked before the rows are read, as in complete_wish
  PERFORM 1 FROM public.wishs WHERE id = p_wish_id FOR NO KEY UPDATE;

  SELECT * INTO v_scope FROM public.completed_wish_scope(p_wish_id);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Completed wish not found for current user';
  END IF;

  -- What the user received is taken off every target row; the rows left with
  -- nothing go (the user's own row always does).
  DELETE FROM public.user_completed_wishs AS c
  WHERE c.wish_id = p_wish_id
    AND c.user_id IN (
      SELECT public.completed_wish_targets(v_scope.wishlist_id, v_scope.all_members)
    )
    AND c.quantity <= v_scope.quantity;

  UPDATE public.user_completed_wishs AS c
  SET quantity = c.quantity - v_scope.quantity
  WHERE c.wish_id = p_wish_id
    AND c.user_id IN (
      SELECT public.completed_wish_targets(v_scope.wishlist_id, v_scope.all_members)
    );

  IF v_scope.all_members THEN
    PERFORM public.log_wishlist_activity(v_scope.wishlist_id, 'wish_restored', p_wish_id,
      p_metadata => jsonb_build_object(
        'wish_name', (SELECT w.name FROM public.wishs w WHERE w.id = p_wish_id),
        'quantity', v_scope.quantity));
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

  IF public.is_collaborative_wishlist(p_target_wishlist_id) THEN
    RAISE EXCEPTION 'A wish cannot be restored to a collaborative wishlist';
  END IF;

  -- Received by someone else too (a former member of the wishlist): moving
  -- it would put back a wish they still have as received
  IF EXISTS (
    SELECT 1
    FROM public.user_completed_wishs c
    WHERE c.wish_id = p_wish_id
      AND c.user_id <> auth.uid()
  ) THEN
    RAISE EXCEPTION 'A wish received by others cannot be restored to another wishlist';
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


-- 6. year_recap_stats: same definition as 20261101100000, except that the
-- received wishes are the user's rows from any wishlist.

CREATE OR REPLACE FUNCTION public.year_recap_stats(p_user uuid, p_year integer)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_start date;
  v_end date;
  v_xmas date;
  v_own_birthday date;
  v_received integer;
  v_offered integer;
  v_longest jsonb;
  v_wishes_added integer;
  v_new_friends integer;
  v_max_same_friend integer;
  v_bookings_total integer;
  v_last_minute integer;
  v_most_gifted text;
  v_party_received integer;
BEGIN
  IF p_user IS NULL OR p_year IS NULL OR p_year NOT BETWEEN 2000 AND 2100 THEN
    RAISE EXCEPTION 'invalid_year_recap_arguments' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  v_start := make_date(p_year, 1, 1);
  v_end := make_date(p_year, 12, 31);
  v_xmas := make_date(p_year, 12, 25);

  SELECT public.year_recap_birthday_in(b.month, b.day, p_year)
  INTO v_own_birthday
  FROM public.profile_birthdays b
  WHERE b.profile_id = p_user;

  -- Received wishes of the year.
  WITH received AS (
    SELECT c.completed_at,
           w.id AS wish_id,
           w.name AS wish_name,
           (w.created_at AT TIME ZONE 'Europe/Paris')::date AS created_on
    FROM public.user_completed_wishs c
    JOIN public.wishs w ON w.id = c.wish_id
    -- Any wishlist: a collaborator received the wishes of a collaborative
    -- wishlist too (20261129130000)
    WHERE c.user_id = p_user
      AND c.completed_at BETWEEN v_start AND v_end
  ), longest AS (
    SELECT r.*
    FROM received r
    ORDER BY (r.completed_at - r.created_on) DESC, r.completed_at, r.wish_id
    LIMIT 1
  )
  SELECT
    (SELECT count(*) FROM received),
    (SELECT jsonb_build_object(
        'wish_id', l.wish_id,
        'wish_name', l.wish_name,
        'created_on', l.created_on,
        'completed_on', l.completed_at,
        'days', greatest(l.completed_at - l.created_on, 0))
     FROM longest l),
    (SELECT count(*) FROM received r WHERE r.completed_at IN (v_xmas, v_own_birthday))
  INTO v_received, v_longest, v_party_received;

  -- Bookings of the year, with the receipt of the owner of the wishlist.
  WITH bookings AS (
    SELECT t.quantity,
           wl.id_owner,
           (t.created_at AT TIME ZONE 'Europe/Paris')::date AS booked_on,
           r.quantity AS received_quantity,
           r.completed_at AS received_on,
           ob.month AS owner_month,
           ob.day AS owner_day
    FROM public.wish_taken_by_user t
    JOIN public.wishs w ON w.id = t.wish_id
    JOIN public.wishlists wl ON wl.id = w.wishlist_id
    LEFT JOIN public.user_completed_wishs r ON r.wish_id = t.wish_id AND r.user_id = wl.id_owner
    LEFT JOIN public.profile_birthdays ob ON ob.profile_id = wl.id_owner
      AND public.can_user_read_birthday(p_user, wl.id_owner)
    WHERE t.user_id = p_user
      -- old self-bookings of an owner on his own wishes are not gifts
      AND t.user_id <> wl.id_owner
  ), offered AS (
    SELECT b.id_owner
    FROM bookings b
    WHERE b.received_quantity >= b.quantity
      AND b.received_on BETWEEN v_start AND v_end
      -- booked after the reception: not a gift for it
      AND b.booked_on <= b.received_on
  ), offered_by_friend AS (
    SELECT o.id_owner, count(*) AS n FROM offered o GROUP BY o.id_owner
  ), top_friend AS (
    -- NULL pseudo when the first place is shared
    SELECT CASE WHEN count(*) = 1 THEN max(p.pseudo) END AS pseudo
    FROM offered_by_friend f
    JOIN public.profiles p ON p.id = f.id_owner
    WHERE f.n = (SELECT max(n) FROM offered_by_friend)
  ), booked_in_year AS (
    SELECT b.*
    FROM bookings b
    WHERE b.booked_on BETWEEN v_start AND v_end
  )
  SELECT
    (SELECT count(*) FROM offered),
    COALESCE((SELECT max(n) FROM offered_by_friend), 0),
    (SELECT count(*) FROM booked_in_year),
    (SELECT count(*) FROM booked_in_year b
      WHERE (v_xmas - b.booked_on) BETWEEN 0 AND 3
         OR (b.owner_month IS NOT NULL AND (
               (public.year_recap_birthday_in(b.owner_month, b.owner_day, p_year) - b.booked_on) BETWEEN 0 AND 3
            OR (public.year_recap_birthday_in(b.owner_month, b.owner_day, p_year + 1) - b.booked_on) BETWEEN 0 AND 3))),
    (SELECT t.pseudo FROM top_friend t)
  INTO v_offered, v_max_same_friend, v_bookings_total, v_last_minute, v_most_gifted;

  SELECT count(*)
  INTO v_wishes_added
  FROM public.wishs w
  JOIN public.wishlists wl ON wl.id = w.wishlist_id
  WHERE wl.id_owner = p_user
    AND (w.created_at AT TIME ZONE 'Europe/Paris')::date BETWEEN v_start AND v_end;

  SELECT count(*)
  INTO v_new_friends
  FROM public.friendships f
  WHERE f.status = 'accepted'
    AND p_user IN (f.requester_id, f.receiver_id)
    AND (f.updated_at AT TIME ZONE 'Europe/Paris')::date BETWEEN v_start AND v_end;

  RETURN jsonb_build_object(
    'received', v_received,
    'offered', v_offered,
    'longest_awaited', v_longest,
    'wishes_added', v_wishes_added,
    'new_friends', v_new_friends,
    'max_offered_same_friend', v_max_same_friend,
    'last_minute_bookings', v_last_minute,
    'bookings_total', v_bookings_total,
    'last_minute_share',
      CASE WHEN v_bookings_total = 0 THEN 0
           ELSE round(v_last_minute::numeric / v_bookings_total, 4) END,
    'received_on_party_day', v_party_received,
    -- internal: get_my_year_recap moves it out of stats
    'most_gifted_friend', v_most_gifted
  );
END $$;

REVOKE ALL ON FUNCTION public.year_recap_stats(uuid, integer) FROM PUBLIC, anon, authenticated;


-- Tests: supabase-tests/shared_completed_wishes.sql.
