-- Whether a wishlist has accepted collaborators, without exposing them.
--
-- Since 20261204140000, a former member no longer reads the accepted rows of
-- wishlist_collaborators. The Received screen read them to show the
-- "collaborative wishlist" icon on a wish received from one: it went away
-- for a former member, who still received the wish there. This computed
-- field answers the question alone, for the readers of the wishlist (the
-- former member reads it through the wish they received, 20261204140000).
--
-- PostgREST exposes a function taking the row of a table as a computed field
-- of that table: the app selects has_accepted_collaborators with the columns
-- of wishlists. It can also be called directly as an RPC with any row, so it
-- answers only about a wishlist the caller can read.
CREATE OR REPLACE FUNCTION public.has_accepted_collaborators(p_wishlist public.wishlists)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.wishlist_collaborators c
    WHERE c.wishlist_id = p_wishlist.id
      AND c.status = 'accepted'
  )
  AND public.can_read_wishlist(p_wishlist.id);
$$;

REVOKE ALL ON FUNCTION public.has_accepted_collaborators(public.wishlists) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_accepted_collaborators(public.wishlists) TO authenticated;
