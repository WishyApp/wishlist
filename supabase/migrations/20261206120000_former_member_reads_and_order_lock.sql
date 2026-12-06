-- Follow-ups of 20261204140000_collaborators_for_wishlist_readers, already
-- applied on dev.
--
-- 1. The received wishes of the others stay closed to a former member.
--    20261204140000 added a "received row" branch to can_read_wish, so that
--    a former member keeps reading the wish they received. can_read_completed_wish
--    (20261018120000), behind the SELECT policy of user_completed_wishs, goes
--    through can_read_wish, so a former member also read the rows of that
--    wish of the members who joined after them (user_id, completed_by), in
--    realtime. It now keeps the rule it had before the collaborative
--    wishlists: the wishlist is theirs, one they are a member of, or public,
--    or they booked the wish. A user's own row stays readable through the
--    policy (user_id = auth.uid()).
--
-- 2. reorder_my_wishlists locks the user's memberships before writing their
--    order rows (details in the function).

-- 1. Same signature, attributes and privileges as in 20261018120000.
CREATE OR REPLACE FUNCTION public.can_read_completed_wish(
  p_wish_id bigint
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT COALESCE(
    (
      SELECT public.is_own_or_public_wishlist(w.wishlist_id)
        OR EXISTS (
          SELECT 1
          FROM public.wish_taken_by_user t
          WHERE t.wish_id = w.id
            AND t.user_id = (SELECT auth.uid())
        )
      FROM public.wishs w
      WHERE w.id = p_wish_id
    ),
    false
  );
$$;

REVOKE ALL ON FUNCTION public.can_read_completed_wish(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_completed_wish(bigint) TO authenticated;

-- 2. Same signature and privileges as in 20261204140000.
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

  -- The user's memberships, locked: a member removed during the call is
  -- either removed before (no order row is written) or waits for the end of
  -- the call (its trigger then deletes the row written here). Without the
  -- lock, the trigger could run between the check and the insert, and the
  -- order row would outlive the membership, and the account.
  PERFORM 1
  FROM public.wishlist_collaborators c
  WHERE c.user_id = (SELECT auth.uid())
    AND c.wishlist_id = ANY (p_wishlist_ids)
    AND c.status = 'accepted'
  FOR SHARE;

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
