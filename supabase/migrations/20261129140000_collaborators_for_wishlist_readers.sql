-- Collaborative wishlists, part 5: what the app needs to show them.
--
-- 1. The members of a wishlist are shown to whoever reads it. A friend
--    looking at a public collaborative wishlist sees "Romain & Julie" and
--    their avatars, and finds the list on Julie's profile too. The accepted
--    rows of wishlist_collaborators become readable by the users who read
--    the wishlist (can_read_wishlist), and so do the members' profiles.
--    Pending invitations stay visible to the members and to the invitee only.
--
-- 2. Each member orders their own wishlists. wishlists."order" is the owner's
--    order of their wishlists; a collaborator's place for a collaborative
--    wishlist is wishlist_collaborators."order". A new member gets the
--    wishlist after their other ones. reorder_my_wishlists(ids) writes one
--    order for the user's wishlists, owned or collaborative, in one call (the
--    app used to send one update per wishlist, which a collaborator may not
--    send: "order" is the owner's, see 20261129110000).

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
    OR (status = 'accepted' AND public.can_read_wishlist(wishlist_id))
  );

-- As in 20261129100000, plus the accepted collaborators of a readable
-- wishlist (like the owners of readable wishlists).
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
        AND public.can_read_wishlist(c.wishlist_id)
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
          wl.id_owner = p_profile_id
          OR EXISTS (
            SELECT 1
            FROM public.wishlist_collaborators other
            WHERE other.wishlist_id = mine.wishlist_id
              AND other.user_id = p_profile_id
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

ALTER TABLE public.wishlist_collaborators
  ADD COLUMN IF NOT EXISTS "order" smallint NOT NULL DEFAULT 0;

-- Next free place in the current user's wishlists, owned (not archived) or
-- collaborative.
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
    SELECT c."order"
    FROM public.wishlist_collaborators c
    WHERE c.user_id = p_user_id
      AND c.status = 'accepted'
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
BEGIN
  IF p_accept THEN
    UPDATE public.wishlist_collaborators AS c
    SET status = 'accepted',
        responded_at = now(),
        "order" = public.next_wishlist_order_of((SELECT auth.uid()))
    FROM public.wishlists AS wl
    WHERE c.wishlist_id = p_wishlist_id
      AND c.user_id = (SELECT auth.uid())
      AND c.status = 'pending'
      AND wl.id = c.wishlist_id
      AND wl.deleted_at IS NULL;
  ELSE
    DELETE FROM public.wishlist_collaborators AS c
    WHERE c.wishlist_id = p_wishlist_id
      AND c.user_id = (SELECT auth.uid())
      AND c.status = 'pending';
  END IF;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation not found';
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.respond_to_invitation(bigint, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.respond_to_invitation(bigint, boolean) TO authenticated;

-- The ids in the order the user sees them: position i (from 0) goes to
-- wishlists."order" for a wishlist they own, to their collaborator row for a
-- collaborative one. Other ids are ignored. Rows already in place are not
-- rewritten (no realtime event, no updated_at change).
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

  UPDATE public.wishlist_collaborators AS c
  SET "order" = (ids.ord - 1)::smallint
  FROM unnest(p_wishlist_ids) WITH ORDINALITY AS ids(id, ord)
  WHERE c.wishlist_id = ids.id
    AND c.user_id = (SELECT auth.uid())
    AND c.status = 'accepted'
    AND c."order" IS DISTINCT FROM (ids.ord - 1)::smallint;
END;
$$;

REVOKE ALL ON FUNCTION public.reorder_my_wishlists(bigint[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.reorder_my_wishlists(bigint[]) TO authenticated;


-- Tests: supabase-tests/collaborators_for_wishlist_readers.sql.
