-- delete_or_archive_wishlist returns the image paths (wishs.icon_url) of the
-- wishes it deleted, so that the app can remove them from the Storage bucket
-- wish-images. Deleting a wishlist used to leave every image of its wishes
-- behind (orphan files).
--
-- Storage objects cannot be deleted from SQL (Storage API only), and the
-- DELETE policy of wish-images (can_write_wish_image) accepts the legacy
-- "<wish id>/..." paths only while the wish row still exists. So the app
-- deletes the files after this call, from the returned paths: that works for
-- the "<user id>/<wish id>/..." paths. The legacy paths cannot be deleted by
-- the client once the rows are gone and remain orphans (see the app).
--
-- Only the wishes actually deleted are returned: the received wishes of an
-- archived wishlist are kept, with their image.
--
-- Return type change: DROP + CREATE (and the grants again). An old app only
-- does `rpc(...)` and ignores the body: PostgREST answers 200 with a JSON
-- array instead of 204, which it does not read. Same signature, same
-- behaviour otherwise.
--
-- Tests: supabase-tests/delete_wishlist_image_paths.sql.

DROP FUNCTION IF EXISTS public.delete_or_archive_wishlist(bigint);

CREATE FUNCTION public.delete_or_archive_wishlist(
  p_wishlist_id bigint
)
RETURNS text[]
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  has_completed_wishes boolean;
  image_paths text[];
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM public.wishlists
    WHERE id = p_wishlist_id
      AND id_owner = auth.uid()
      AND deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Wishlist not found or not owned by current user';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.user_completed_wishs completed
    LEFT JOIN public.wishs wish ON wish.id = completed.wish_id
    WHERE completed.from_wishlist_id = p_wishlist_id
      OR wish.wishlist_id = p_wishlist_id
  ) INTO has_completed_wishes;

  IF NOT has_completed_wishes THEN
    -- The wishes are deleted by the cascade: read their paths first.
    SELECT coalesce(array_agg(wish.icon_url), '{}')
    INTO image_paths
    FROM public.wishs AS wish
    WHERE wish.wishlist_id = p_wishlist_id
      AND wish.icon_url IS NOT NULL
      AND wish.icon_url <> '';

    DELETE FROM public.wishlists WHERE id = p_wishlist_id;
    RETURN image_paths;
  END IF;

  WITH deleted AS (
    DELETE FROM public.wishs AS wish
    WHERE wish.wishlist_id = p_wishlist_id
      AND NOT EXISTS (
        SELECT 1
        FROM public.user_completed_wishs completed
        WHERE completed.wish_id = wish.id
      )
    RETURNING wish.icon_url
  )
  SELECT coalesce(array_agg(icon_url), '{}')
  INTO image_paths
  FROM deleted
  WHERE icon_url IS NOT NULL
    AND icon_url <> '';

  UPDATE public.wishlists
  SET deleted_at = now()
  WHERE id = p_wishlist_id;

  RETURN image_paths;
END;
$$;

REVOKE ALL ON FUNCTION public.delete_or_archive_wishlist(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_or_archive_wishlist(bigint) TO authenticated;
