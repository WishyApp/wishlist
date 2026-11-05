-- delete_or_archive_wishlist returns the image paths of the wishes it deletes
-- (20261105100000_delete_wishlist_returns_image_paths).
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

-- Functions created by postgres have no EXECUTE for PUBLIC by default
-- (20261012110000_restrict_anon_privileges). Rolled back with the rest.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

CREATE FUNCTION pg_temp.act_as(user_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', user_id::text, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
END $$;

CREATE FUNCTION pg_temp.expect_paths(label text, actual text[], expected text[])
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF actual IS NULL
     OR (SELECT coalesce(array_agg(p ORDER BY p), '{}') FROM unnest(actual) p)
        IS DISTINCT FROM
        (SELECT coalesce(array_agg(p ORDER BY p), '{}') FROM unnest(expected) p) THEN
    RAISE EXCEPTION 'FAIL %: got %, expected %', label, actual, expected;
  END IF;
  RAISE NOTICE 'ok   %', label;
END $$;

INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-e000-0000000000a1');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e000-0000000000a1', 'img_paths_a');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (990001, 'Plain list',    '00000000-0000-4000-e000-0000000000a1', '#FFFFFF', '00000000-0000-4000-e000-0000000000a1', 'public'),
  (990002, 'Archived list', '00000000-0000-4000-e000-0000000000a1', '#FFFFFF', '00000000-0000-4000-e000-0000000000a1', 'public'),
  (990003, 'Empty list',    '00000000-0000-4000-e000-0000000000a1', '#FFFFFF', '00000000-0000-4000-e000-0000000000a1', 'public');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by, icon_url) VALUES
  (991001, 'with image',   '', 1, 990001, '00000000-0000-4000-e000-0000000000a1', '00000000-0000-4000-e000-0000000000a1/991001/wish_image_1.webp'),
  (991002, 'legacy image', '', 1, 990001, '00000000-0000-4000-e000-0000000000a1', '991002/wish_image_1.webp'),
  (991003, 'no image',     '', 1, 990001, '00000000-0000-4000-e000-0000000000a1', NULL),
  (991004, 'empty image',  '', 1, 990001, '00000000-0000-4000-e000-0000000000a1', ''),
  (991005, 'to delete',    '', 1, 990002, '00000000-0000-4000-e000-0000000000a1', '00000000-0000-4000-e000-0000000000a1/991005/wish_image_1.webp'),
  (991006, 'received',     '', 1, 990002, '00000000-0000-4000-e000-0000000000a1', '00000000-0000-4000-e000-0000000000a1/991006/wish_image_1.webp');
INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity) VALUES
  ('00000000-0000-4000-e000-0000000000a1', 991006, 990002, 1);

SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');

-- Delete case: the paths of the wishes that carry an image.
SELECT pg_temp.expect_paths('delete returns the image paths',
  public.delete_or_archive_wishlist(990001),
  ARRAY['00000000-0000-4000-e000-0000000000a1/991001/wish_image_1.webp',
        '991002/wish_image_1.webp']);

-- Archive case: only the deleted wish, never the received one.
SELECT pg_temp.expect_paths('archive returns the deleted wishes paths only',
  public.delete_or_archive_wishlist(990002),
  ARRAY['00000000-0000-4000-e000-0000000000a1/991005/wish_image_1.webp']);

-- No image at all: an empty array, never NULL.
SELECT pg_temp.expect_paths('an empty wishlist returns an empty array',
  public.delete_or_archive_wishlist(990003), '{}');

RESET ROLE;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.wishlists WHERE id IN (990001, 990003)) THEN
    RAISE EXCEPTION 'FAIL the wishlists without a received wish must be deleted';
  END IF;
  IF (SELECT deleted_at FROM public.wishlists WHERE id = 990002) IS NULL THEN
    RAISE EXCEPTION 'FAIL the wishlist with a received wish must be archived';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.wishs WHERE id = 991006)
     OR EXISTS (SELECT 1 FROM public.wishs WHERE id = 991005) THEN
    RAISE EXCEPTION 'FAIL archiving must keep the received wish and delete the other';
  END IF;
  RAISE NOTICE 'ok   behaviour unchanged (delete / archive)';
END $$;

ROLLBACK;
