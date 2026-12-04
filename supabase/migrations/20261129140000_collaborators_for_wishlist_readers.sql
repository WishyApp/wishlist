-- Collaborative wishlists, part 5: what the app needs to show them.
--
-- 1. The members of a wishlist are shown to whoever reads it. A friend
--    looking at a public collaborative wishlist sees "Romain & Julie" and
--    their avatars, and finds the list on Julie's profile too. The accepted
--    rows of wishlist_collaborators become readable by the users who read
--    the wishlist as its owner, a member or a reader of a public list (or
--    as a booker), and so do the members' profiles. Not through a received
--    wish (section 3): a former member who received a gift keeps reading that
--    wish, not who joined the list after them. Pending invitations stay
--    visible to the members and to the invitee only. The author of a wish
--    (created_by) is readable by the members of its wishlist: "Added by" keeps
--    a name once the author left.
--
-- 2. Each member orders their own wishlists. wishlists."order" is the owner's
--    order of their wishlists; a collaborator's place for a collaborative
--    wishlist is in wishlist_member_orders, a table of its own that only its
--    user reads and that is not in the realtime publication (on
--    wishlist_collaborators, readable by the readers of the list, a member
--    sorting their home would have sent an event to everyone watching it). A
--    new member gets the wishlist after their other ones.
--    reorder_my_wishlists(ids) writes one order for the user's wishlists,
--    owned or collaborative, in one call (the app used to send one update per
--    wishlist, which a collaborator may not send: "order" is the owner's, see
--    20261129110000). Two invitations accepted at the same time may get the
--    same place: the app sorts by creation date next.
--
-- 3. A user keeps reading the wishes they received and their wishlist, like
--    a booker keeps reading the wishes they booked. A member who leaves a
--    private collaborative wishlist keeps their received wishes (spec): the
--    "Received" screen joins the wish and its wishlist, which they no longer
--    read as a member. Opens nothing else of the wishlist: its other wishes
--    stay hidden.

-- 1. Readers of a wishlist read its members

DROP POLICY IF EXISTS "Members read the collaborators of their wishlists" ON public.wishlist_collaborators;
DROP POLICY IF EXISTS "Users read the collaborators of the wishlists they can read" ON public.wishlist_collaborators;
CREATE POLICY "Users read the collaborators of the wishlists they can read"
  ON public.wishlist_collaborators
  FOR SELECT
  TO authenticated
  USING (
    user_id = (SELECT auth.uid())
    OR public.is_wishlist_member(wishlist_id)
    OR (
      status = 'accepted'
      AND (
        public.is_own_or_public_wishlist(wishlist_id)
        OR public.has_booked_wish_in(wishlist_id)
      )
    )
  );

-- As in 20261129100000, plus the accepted collaborators of a wishlist read as
-- its owner, a member, a reader of a public list or a booker (not through a
-- received wish, see above), and the authors of the wishes of the
-- wishlists the user is a member of.
CREATE OR REPLACE FUNCTION public.can_read_profile(p_profile_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    p_profile_id = (SELECT auth.uid())
    -- No friendship gives NULL: coalesce keeps the result a plain boolean
    OR COALESCE(public.friendship_status_between((SELECT auth.uid()), p_profile_id) IN ('pending', 'accepted'), false)
    OR EXISTS (
      SELECT 1
      FROM public.wishlists wl
      WHERE wl.id_owner = p_profile_id
        AND public.can_read_wishlist(wl.id)
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishlist_collaborators c
      WHERE c.user_id = p_profile_id
        AND c.status = 'accepted'
        AND (
          public.is_own_or_public_wishlist(c.wishlist_id)
          OR public.has_booked_wish_in(c.wishlist_id)
        )
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishs w
      WHERE w.created_by = p_profile_id
        AND public.is_wishlist_member(w.wishlist_id)
    )
    OR EXISTS (
      SELECT 1
      FROM public.wish_taken_by_user t
      WHERE t.user_id = p_profile_id
        AND public.can_read_wish_bookings(t.wish_id)
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishlist_collaborators mine
      JOIN public.wishlists wl ON wl.id = mine.wishlist_id
      WHERE mine.user_id = (SELECT auth.uid())
        AND (
          -- An invitee reads the owner only (20261129100000)
          wl.id_owner = p_profile_id
          OR (
            mine.status = 'accepted'
            AND EXISTS (
              SELECT 1
              FROM public.wishlist_collaborators other
              WHERE other.wishlist_id = mine.wishlist_id
                AND other.user_id = p_profile_id
            )
          )
        )
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishlist_collaborators c
      JOIN public.wishlists wl ON wl.id = c.wishlist_id
      WHERE c.user_id = p_profile_id
        AND wl.id_owner = (SELECT auth.uid())
    );
$$;

REVOKE ALL ON FUNCTION public.can_read_profile(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_profile(uuid) TO authenticated;


-- 2. Order of a collaborative wishlist for a collaborator

-- No foreign key on user_id: a junction of profiles and wishlists would make
-- the embedding of wishlists -> profiles ambiguous for PostgREST (the
-- published app embeds it). The row goes with the collaborator row
-- (touch_wishlist_of_collaborator, section 4) or the wishlist.
CREATE TABLE IF NOT EXISTS public.wishlist_member_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  wishlist_id bigint NOT NULL
    REFERENCES public.wishlists (id) ON UPDATE CASCADE ON DELETE CASCADE,
  "order" smallint NOT NULL DEFAULT 0,
  CONSTRAINT wishlist_member_orders_user_id_wishlist_id_key UNIQUE (user_id, wishlist_id)
);

CREATE INDEX IF NOT EXISTS wishlist_member_orders_wishlist_id_idx
  ON public.wishlist_member_orders (wishlist_id);

-- Read by its user only; written by the functions below only.
REVOKE ALL ON public.wishlist_member_orders FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.wishlist_member_orders TO authenticated;

ALTER TABLE public.wishlist_member_orders ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users read their own wishlist orders" ON public.wishlist_member_orders;
CREATE POLICY "Users read their own wishlist orders"
  ON public.wishlist_member_orders
  FOR SELECT
  TO authenticated
  USING (user_id = (SELECT auth.uid()));

-- Next free place in the user's wishlists, owned or collaborative, not
-- archived.
CREATE OR REPLACE FUNCTION public.next_wishlist_order_of(p_user_id uuid)
RETURNS smallint
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT (COALESCE(max(o), -1) + 1)::smallint
  FROM (
    SELECT wl."order" AS o
    FROM public.wishlists wl
    WHERE wl.id_owner = p_user_id
      AND wl.deleted_at IS NULL
    UNION ALL
    SELECT mo."order"
    FROM public.wishlist_member_orders mo
    JOIN public.wishlist_collaborators c
      ON c.wishlist_id = mo.wishlist_id AND c.user_id = mo.user_id AND c.status = 'accepted'
    JOIN public.wishlists wl ON wl.id = mo.wishlist_id AND wl.deleted_at IS NULL
    WHERE mo.user_id = p_user_id
  ) AS s;
$$;

REVOKE ALL ON FUNCTION public.next_wishlist_order_of(uuid) FROM PUBLIC, anon, authenticated;

-- Same definition as 20261129100000; an accepted wishlist comes after the
-- user's other ones.
CREATE OR REPLACE FUNCTION public.respond_to_invitation(
  p_wishlist_id bigint,
  p_accept boolean
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_order smallint;
BEGIN
  -- A malformed call must not decline the invitation
  IF p_accept IS NULL THEN
    RAISE EXCEPTION 'p_accept must be true or false';
  END IF;

  IF p_accept THEN
    v_order := public.next_wishlist_order_of((SELECT auth.uid()));

    UPDATE public.wishlist_collaborators AS c
    SET status = 'accepted',
        responded_at = now()
    FROM public.wishlists AS wl
    WHERE c.wishlist_id = p_wishlist_id
      AND c.user_id = (SELECT auth.uid())
      AND c.status = 'pending'
      AND wl.id = c.wishlist_id
      AND wl.deleted_at IS NULL;

    IF FOUND THEN
      INSERT INTO public.wishlist_member_orders (user_id, wishlist_id, "order")
      VALUES ((SELECT auth.uid()), p_wishlist_id, v_order)
      ON CONFLICT (user_id, wishlist_id) DO UPDATE SET "order" = EXCLUDED."order";
      RETURN;
    END IF;
  ELSE
    DELETE FROM public.wishlist_collaborators AS c
    WHERE c.wishlist_id = p_wishlist_id
      AND c.user_id = (SELECT auth.uid())
      AND c.status = 'pending';
    IF FOUND THEN
      RETURN;
    END IF;
  END IF;

  RAISE EXCEPTION 'Invitation not found';
END;
$$;

REVOKE ALL ON FUNCTION public.respond_to_invitation(bigint, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.respond_to_invitation(bigint, boolean) TO authenticated;

-- The ids in the order the user sees them: position i (from 0) goes to
-- wishlists."order" for a wishlist they own, to their own order row for a
-- collaborative one they are a member of. Other ids are ignored. Rows already
-- in place are not rewritten (no realtime event, no updated_at change).
CREATE OR REPLACE FUNCTION public.reorder_my_wishlists(p_wishlist_ids bigint[])
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.wishlists AS wl
  SET "order" = (ids.ord - 1)::smallint
  FROM unnest(p_wishlist_ids) WITH ORDINALITY AS ids(id, ord)
  WHERE wl.id = ids.id
    AND wl.id_owner = (SELECT auth.uid())
    AND wl."order" IS DISTINCT FROM (ids.ord - 1)::smallint;

  INSERT INTO public.wishlist_member_orders AS mo (user_id, wishlist_id, "order")
  SELECT (SELECT auth.uid()), ids.id, (ids.ord - 1)::smallint
  FROM unnest(p_wishlist_ids) WITH ORDINALITY AS ids(id, ord)
  WHERE public.collaborator_role_of(ids.id) IS NOT NULL
  ON CONFLICT (user_id, wishlist_id) DO UPDATE
    SET "order" = EXCLUDED."order"
    WHERE mo."order" IS DISTINCT FROM EXCLUDED."order";
END;
$$;

REVOKE ALL ON FUNCTION public.reorder_my_wishlists(bigint[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.reorder_my_wishlists(bigint[]) TO authenticated;


-- 3. Received wishes stay readable. Same signatures, attributes and grants as
-- in 20261012100000; the wishlists policy as in 20261129100000.

-- The current user received a wish of the wishlist. Reads neither wishlists
-- nor wishs, so the policy of wishlists can call it.
CREATE OR REPLACE FUNCTION public.has_received_wish_in(p_wishlist_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_completed_wishs c
    WHERE c.from_wishlist_id = p_wishlist_id
      AND c.user_id = (SELECT auth.uid())
  );
$$;

REVOKE ALL ON FUNCTION public.has_received_wish_in(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_received_wish_in(bigint) TO authenticated;

CREATE OR REPLACE FUNCTION public.can_read_wishlist(p_wishlist_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT public.is_own_or_public_wishlist(p_wishlist_id)
  OR public.has_booked_wish_in(p_wishlist_id)
  OR public.has_received_wish_in(p_wishlist_id);
$$;

-- Its wishlist is theirs, one they are a member of, or public; or they
-- booked or received the wish.
CREATE OR REPLACE FUNCTION public.can_read_wish(p_wish_id bigint, p_wishlist_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT public.is_own_or_public_wishlist(p_wishlist_id)
  OR EXISTS (
    SELECT 1
    FROM public.wish_taken_by_user t
    WHERE t.wish_id = p_wish_id
      AND t.user_id = (SELECT auth.uid())
  )
  OR EXISTS (
    SELECT 1
    FROM public.user_completed_wishs c
    WHERE c.wish_id = p_wish_id
      AND c.user_id = (SELECT auth.uid())
  );
$$;

REVOKE ALL ON FUNCTION public.can_read_wishlist(bigint) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.can_read_wish(bigint, bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_wishlist(bigint) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_read_wish(bigint, bigint) TO authenticated;

DROP POLICY IF EXISTS "Users can read their own and public wishlists" ON public.wishlists;
CREATE POLICY "Users can read their own and public wishlists"
  ON public.wishlists
  FOR SELECT
  TO authenticated
  USING (
    id_owner = (SELECT auth.uid())
    OR visibility = 'public'
    OR public.has_booked_wish_in(id)
    OR public.has_received_wish_in(id)
    OR public.is_linked_to_wishlist(id)
  );


-- 4. The homes follow the changes. The app listens to the changes of the
-- user's wishlists (id_owner) and of their own collaborator rows.
--
-- - The owner: an invitation sent, accepted, declined, or a member leaving
--   changes another user's row, and the owner's list of wishlists would keep
--   its old members (no collaborative icon, the move dialog offering a list
--   that refuses the move). A change of members or roles touches the
--   wishlist row: an UPDATE that changes nothing, which Realtime sends to the
--   owner. updated_at is kept (set_wishlists_updated_at) and nothing is
--   logged (no field changed). A member who goes loses their order row too.
-- - The collaborators: a change of the wishlist by its owner (renamed,
--   recolored, archived...) changes no row of theirs. It touches the
--   accepted collaborator rows (nothing logged: neither status nor role
--   changes). Archiving also cancels the pending invitations: they could no
--   longer be accepted, and their home card would stay.

CREATE OR REPLACE FUNCTION public.touch_wishlist_of_collaborator()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.wishlists
  SET updated_at = updated_at
  WHERE id = COALESCE(NEW.wishlist_id, OLD.wishlist_id);

  IF TG_OP = 'DELETE' THEN
    DELETE FROM public.wishlist_member_orders mo
    WHERE mo.wishlist_id = OLD.wishlist_id
      AND mo.user_id = OLD.user_id;
  END IF;
  RETURN NULL;
END;
$$;

REVOKE ALL ON FUNCTION public.touch_wishlist_of_collaborator() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS touch_wishlist_of_collaborator ON public.wishlist_collaborators;
CREATE TRIGGER touch_wishlist_of_collaborator
  AFTER INSERT OR DELETE OR UPDATE OF status, role ON public.wishlist_collaborators
  FOR EACH ROW
  EXECUTE FUNCTION public.touch_wishlist_of_collaborator();

CREATE OR REPLACE FUNCTION public.touch_collaborators_of_wishlist()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF OLD.deleted_at IS NULL AND NEW.deleted_at IS NOT NULL THEN
    DELETE FROM public.wishlist_collaborators c
    WHERE c.wishlist_id = NEW.id
      AND c.status = 'pending';
  END IF;

  UPDATE public.wishlist_collaborators c
  SET updated_at = now()
  WHERE c.wishlist_id = NEW.id
    AND c.status = 'accepted';
  RETURN NULL;
END;
$$;

REVOKE ALL ON FUNCTION public.touch_collaborators_of_wishlist() FROM PUBLIC, anon, authenticated;

-- Not for a reorder nor for the touch above (nothing else changes)
DROP TRIGGER IF EXISTS touch_collaborators_of_wishlist ON public.wishlists;
CREATE TRIGGER touch_collaborators_of_wishlist
  AFTER UPDATE ON public.wishlists
  FOR EACH ROW
  WHEN (
    (to_jsonb(OLD) - 'order' - 'updated_at' - 'updated_by')
    IS DISTINCT FROM (to_jsonb(NEW) - 'order' - 'updated_at' - 'updated_by')
  )
  EXECUTE FUNCTION public.touch_collaborators_of_wishlist();


-- Tests: supabase-tests/collaborators_for_wishlist_readers.sql.
