-- Collaborative wishlists: members write the wishlist, its wishes and their
-- images (20261204110000_wishlist_collaborator_writes).
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

-- Functions created by postgres have no EXECUTE for PUBLIC by default
-- (20261012110000_restrict_anon_privileges): the helpers below are called
-- after switching role. Rolled back with the rest.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

-- Expects the number of rows a statement affects, with the current role.
CREATE FUNCTION pg_temp.expect_rows(label text, statement text, expected int)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  n int;
BEGIN
  EXECUTE statement;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> expected THEN
    RAISE EXCEPTION 'FAIL %: % row(s), expected %', label, n, expected;
  END IF;
  RAISE NOTICE 'ok   % (% row(s))', label, n;
END $$;

-- Expects the statement to fail with an error whose message contains
-- `message`.
CREATE FUNCTION pg_temp.expect_error(label text, statement text, message text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  failed boolean := false;
  err text;
BEGIN
  BEGIN
    EXECUTE statement;
  EXCEPTION WHEN OTHERS THEN
    failed := true;
    err := SQLERRM;
  END;
  IF NOT failed THEN
    RAISE EXCEPTION 'FAIL %: no error, expected "%"', label, message;
  END IF;
  IF strpos(err, message) = 0 THEN
    RAISE EXCEPTION 'FAIL %: error "%", expected "%"', label, err, message;
  END IF;
  RAISE NOTICE 'ok   % (%)', label, err;
END $$;

CREATE FUNCTION pg_temp.act_as(user_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', user_id::text, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
END $$;

-- Fixtures:
--   O: owner of 950101 (collaborative, private), 950102 and 950104
--      (personal).
--   E: accepted collaborator of 950101, owner of 950103 (personal).
--   P: pending invitee of 950101.
--   X: no relation.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-c200-0000000000a0'),
  ('00000000-0000-4000-c200-0000000000e0'),
  ('00000000-0000-4000-c200-0000000000f0'),
  ('00000000-0000-4000-c200-000000000010');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-c200-0000000000a0', 'cwrite_o'),
  ('00000000-0000-4000-c200-0000000000e0', 'cwrite_e'),
  ('00000000-0000-4000-c200-0000000000f0', 'cwrite_p'),
  ('00000000-0000-4000-c200-000000000010', 'cwrite_x');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (950101, 'Shared',     '00000000-0000-4000-c200-0000000000a0', '#FFFFFF', '00000000-0000-4000-c200-0000000000a0', 'private'),
  (950102, 'O personal', '00000000-0000-4000-c200-0000000000a0', '#FFFFFF', '00000000-0000-4000-c200-0000000000a0', 'private'),
  (950103, 'E personal', '00000000-0000-4000-c200-0000000000e0', '#FFFFFF', '00000000-0000-4000-c200-0000000000e0', 'private'),
  (950104, 'O other',    '00000000-0000-4000-c200-0000000000a0', '#FFFFFF', '00000000-0000-4000-c200-0000000000a0', 'private');
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, responded_at, invited_by) VALUES
  (950101, '00000000-0000-4000-c200-0000000000e0', 'accepted', now(), '00000000-0000-4000-c200-0000000000a0'),
  (950101, '00000000-0000-4000-c200-0000000000f0', 'pending',  NULL,  '00000000-0000-4000-c200-0000000000a0');
INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by) VALUES
  (960101, 'Shared wish',     '', 950101, '00000000-0000-4000-c200-0000000000a0'),
  (960102, 'O personal wish', '', 950102, '00000000-0000-4000-c200-0000000000a0'),
  (960103, 'E personal wish', '', 950103, '00000000-0000-4000-c200-0000000000e0'),
  (960104, 'Shared wish to delete', '', 950101, '00000000-0000-4000-c200-0000000000a0');
INSERT INTO storage.objects (bucket_id, name) VALUES
  ('wish-images', '00000000-0000-4000-c200-0000000000a0/960101/owner.webp'),
  ('wish-images', '00000000-0000-4000-c200-0000000000a0/960102/owner.webp');


-- As E, accepted collaborator
SELECT pg_temp.act_as('00000000-0000-4000-c200-0000000000e0');

SELECT pg_temp.expect_rows('member adds a wish',
  $q$INSERT INTO public.wishs (name, description, wishlist_id, updated_by)
     VALUES ('Added by E', '', 950101, '00000000-0000-4000-c200-0000000000e0')$q$, 1);
SELECT pg_temp.expect_error('member adds a wish in the name of another user',
  $q$INSERT INTO public.wishs (name, description, wishlist_id, updated_by)
     VALUES ('x', '', 950101, '00000000-0000-4000-c200-0000000000a0')$q$,
  'row-level security');
SELECT pg_temp.expect_rows('an id chosen by the app is replaced',
  $q$INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by)
     VALUES (960199, 'Chosen id', '', 950101, '00000000-0000-4000-c200-0000000000e0')$q$, 1);
SELECT pg_temp.expect_rows('so the chosen id was not taken',
  $q$SELECT 1 FROM public.wishs WHERE id = 960199$q$, 0);
SELECT pg_temp.expect_error('an id chosen with an image under that id: the id is replaced first',
  $q$INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by, icon_url)
     VALUES (960102, 'Chosen id and image', '', 950101, '00000000-0000-4000-c200-0000000000e0',
             '00000000-0000-4000-c200-0000000000a0/960102/owner.webp')$q$,
  'under its own folder');
-- currval holds for the whole session (a pooled connection): the id of a wish
-- the session created then deleted is not given back
DO $$
DECLARE
  v_deleted bigint;
  v_new bigint;
BEGIN
  INSERT INTO public.wishs (name, description, wishlist_id, updated_by)
    VALUES ('Created then deleted', '', 950101, '00000000-0000-4000-c200-0000000000e0')
    RETURNING id INTO v_deleted;
  DELETE FROM public.wishs WHERE id = v_deleted;
  INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by)
    VALUES (v_deleted, 'Id of the deleted wish', '', 950101, '00000000-0000-4000-c200-0000000000e0')
    RETURNING id INTO v_new;
  IF v_new = v_deleted THEN
    RAISE EXCEPTION 'FAIL the id of a wish deleted in the session was given back';
  END IF;
  DELETE FROM public.wishs WHERE id = v_new;
  RAISE NOTICE 'ok   the id of a wish deleted in the session is not given back';
END $$;
SELECT pg_temp.expect_error('the id of a wish does not change',
  $q$UPDATE public.wishs SET id = 960198, updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 960101$q$,
  'cannot change');
SELECT pg_temp.expect_rows('member updates a wish',
  $q$UPDATE public.wishs SET name = 'Renamed by E', updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 960101$q$, 1);
SELECT pg_temp.expect_rows('member deletes a wish',
  $q$DELETE FROM public.wishs WHERE id = 960104$q$, 1);
SELECT pg_temp.expect_rows('member does not update a wish of the owner''s personal list',
  $q$UPDATE public.wishs SET name = 'x', updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 960102$q$, 0);
SELECT pg_temp.expect_error('member moves a wish out of the collaborative wishlist',
  $q$UPDATE public.wishs SET wishlist_id = 950103, updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 960101$q$,
  'cannot be moved into or out of a collaborative wishlist');
SELECT pg_temp.expect_error('member moves a personal wish into the collaborative wishlist',
  $q$UPDATE public.wishs SET wishlist_id = 950101, updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 960103$q$,
  'cannot be moved into or out of a collaborative wishlist');

SELECT pg_temp.expect_rows('member renames the wishlist and changes its color and icon',
  $q$UPDATE public.wishlists SET name = 'Shared by E', color = '#000000', icon_url = 'gift',
       updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 950101$q$, 1);
SELECT pg_temp.expect_error('member changes the visibility',
  $q$UPDATE public.wishlists SET visibility = 'public', updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 950101$q$,
  'Only the owner');
SELECT pg_temp.expect_error('member shows the bookings',
  $q$UPDATE public.wishlists SET can_owner_see_taken_wish = true, updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 950101$q$,
  'Only the owner');
SELECT pg_temp.expect_error('member takes the wishlist over',
  $q$UPDATE public.wishlists SET id_owner = '00000000-0000-4000-c200-0000000000e0', updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 950101$q$,
  'Only the owner');
SELECT pg_temp.expect_error('member changes the owner''s sort order',
  $q$UPDATE public.wishlists SET "order" = 5, updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 950101$q$,
  'Only the owner');
SELECT pg_temp.expect_error('member archives the wishlist',
  $q$UPDATE public.wishlists SET deleted_at = now(), updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 950101$q$,
  'Only the owner');
SELECT pg_temp.expect_rows('member does not delete the wishlist',
  $q$DELETE FROM public.wishlists WHERE id = 950101$q$, 0);
SELECT pg_temp.expect_error('member does not archive it through the RPC either',
  $q$SELECT public.delete_or_archive_wishlist(950101)$q$,
  'not owned by current user');

SELECT pg_temp.expect_rows('member uploads an image for a wish of the wishlist',
  $q$INSERT INTO storage.objects (bucket_id, name) VALUES ('wish-images', '00000000-0000-4000-c200-0000000000e0/960101/e.webp')$q$, 1);
SELECT pg_temp.expect_rows('member replaces the image the owner uploaded',
  $q$UPDATE storage.objects SET name = name WHERE bucket_id = 'wish-images' AND name = '00000000-0000-4000-c200-0000000000a0/960101/owner.webp'$q$, 1);
SELECT pg_temp.expect_rows('member does not touch the image of a wish of the owner''s personal list',
  $q$UPDATE storage.objects SET name = name WHERE bucket_id = 'wish-images' AND name = '00000000-0000-4000-c200-0000000000a0/960102/owner.webp'$q$, 0);
SELECT pg_temp.expect_error('member does not file an upload under the owner''s folder',
  $q$INSERT INTO storage.objects (bucket_id, name) VALUES ('wish-images', '00000000-0000-4000-c200-0000000000a0/960101/planted.webp')$q$,
  'row-level security');
SELECT pg_temp.expect_error('member does not point a wish at the image of another wish',
  $q$UPDATE public.wishs SET icon_url = '00000000-0000-4000-c200-0000000000a0/960102/owner.webp',
       updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 960101$q$,
  'under its own folder');
SELECT pg_temp.expect_rows('member points a wish at its own image',
  $q$UPDATE public.wishs SET icon_url = '00000000-0000-4000-c200-0000000000e0/960101/e.webp',
       updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 960101$q$, 1);
SELECT pg_temp.expect_rows('member deletes the image the owner uploaded',
  $q$DELETE FROM storage.objects WHERE bucket_id = 'wish-images' AND name = '00000000-0000-4000-c200-0000000000a0/960101/owner.webp'$q$, 1);


-- As O, owner
SELECT pg_temp.act_as('00000000-0000-4000-c200-0000000000a0');

SELECT pg_temp.expect_rows('owner reads the wishes the member added and their author',
  $q$SELECT 1 FROM public.wishs WHERE wishlist_id = 950101 AND updated_by = '00000000-0000-4000-c200-0000000000e0'$q$, 3);
SELECT pg_temp.expect_rows('owner deletes the image a member uploaded',
  $q$DELETE FROM storage.objects WHERE bucket_id = 'wish-images' AND name = '00000000-0000-4000-c200-0000000000e0/960101/e.webp'$q$, 1);
SELECT pg_temp.expect_rows('owner changes the visibility and the sort order',
  $q$UPDATE public.wishlists SET visibility = 'public', "order" = 3, updated_by = '00000000-0000-4000-c200-0000000000a0' WHERE id = 950101$q$, 1);
SELECT pg_temp.expect_error('owner does not hand the wishlist over',
  $q$UPDATE public.wishlists SET id_owner = '00000000-0000-4000-c200-0000000000e0', updated_by = '00000000-0000-4000-c200-0000000000a0' WHERE id = 950101$q$,
  'row-level security');
SELECT pg_temp.expect_rows('owner still moves a wish between personal lists',
  $q$UPDATE public.wishs SET wishlist_id = 950104, updated_by = '00000000-0000-4000-c200-0000000000a0' WHERE id = 960102$q$, 1);
SELECT pg_temp.expect_error('owner does not move a personal wish into the collaborative wishlist',
  $q$UPDATE public.wishs SET wishlist_id = 950101, updated_by = '00000000-0000-4000-c200-0000000000a0' WHERE id = 960102$q$,
  'cannot be moved into or out of a collaborative wishlist');
SELECT pg_temp.expect_error('owner does not move a shared wish to a personal list',
  $q$UPDATE public.wishs SET wishlist_id = 950102, updated_by = '00000000-0000-4000-c200-0000000000a0' WHERE id = 960101$q$,
  'cannot be moved into or out of a collaborative wishlist');


-- As P, pending invitee
SELECT pg_temp.act_as('00000000-0000-4000-c200-0000000000f0');

SELECT pg_temp.expect_error('invitee does not add a wish',
  $q$INSERT INTO public.wishs (name, description, wishlist_id, updated_by)
     VALUES ('x', '', 950101, '00000000-0000-4000-c200-0000000000f0')$q$,
  'row-level security');
SELECT pg_temp.expect_rows('invitee does not rename the wishlist',
  $q$UPDATE public.wishlists SET name = 'x', updated_by = '00000000-0000-4000-c200-0000000000f0' WHERE id = 950101$q$, 0);
SELECT pg_temp.expect_rows('invitee does not delete a wish',
  $q$DELETE FROM public.wishs WHERE id = 960101$q$, 0);
SELECT pg_temp.expect_error('invitee does not upload an image',
  $q$INSERT INTO storage.objects (bucket_id, name) VALUES ('wish-images', '00000000-0000-4000-c200-0000000000a0/960101/p.webp')$q$,
  'row-level security');


-- As X, no relation
SELECT pg_temp.act_as('00000000-0000-4000-c200-000000000010');

SELECT pg_temp.expect_rows('stranger does not update a wish',
  $q$UPDATE public.wishs SET name = 'x', updated_by = '00000000-0000-4000-c200-000000000010' WHERE id = 960101$q$, 0);
SELECT pg_temp.expect_rows('stranger does not delete a wish',
  $q$DELETE FROM public.wishs WHERE id = 960101$q$, 0);


-- A member who left writes nothing, not even the images they uploaded
RESET ROLE;
INSERT INTO storage.objects (bucket_id, name) VALUES
  ('wish-images', '00000000-0000-4000-c200-0000000000e0/960101/before-leaving.webp');
DELETE FROM public.wishlist_collaborators
  WHERE wishlist_id = 950101 AND user_id = '00000000-0000-4000-c200-0000000000e0';
SELECT pg_temp.act_as('00000000-0000-4000-c200-0000000000e0');
SELECT pg_temp.expect_rows('former member does not update a wish',
  $q$UPDATE public.wishs SET name = 'x', updated_by = '00000000-0000-4000-c200-0000000000e0' WHERE id = 960101$q$, 0);
SELECT pg_temp.expect_rows('former member does not replace an image they uploaded',
  $q$UPDATE storage.objects SET name = name WHERE bucket_id = 'wish-images' AND name = '00000000-0000-4000-c200-0000000000e0/960101/before-leaving.webp'$q$, 0);
SELECT pg_temp.expect_error('former member does not upload for that wish again',
  $q$INSERT INTO storage.objects (bucket_id, name) VALUES ('wish-images', '00000000-0000-4000-c200-0000000000e0/960101/again.webp')$q$,
  'row-level security');


-- Whether a wishlist has collaborators is only told about a readable one
-- (950101 was made public above)
RESET ROLE;
UPDATE public.wishlists SET visibility = 'private' WHERE id = 950101;
SELECT pg_temp.act_as('00000000-0000-4000-c200-000000000010');
SELECT pg_temp.expect_rows('a stranger learns nothing of a private wishlist',
  $q$SELECT 1 WHERE public.is_collaborative_wishlist(950101)$q$, 0);


-- Statements not sent by the app (here postgres, with the claims of E still
-- set) are not checked by the triggers
RESET ROLE;
SELECT pg_temp.expect_rows('a maintenance statement moves a shared wish',
  $q$UPDATE public.wishs SET wishlist_id = 950102 WHERE id = 960101$q$, 1);

-- assign_wish_id is the first BEFORE INSERT trigger of wishs (Postgres fires
-- them in name order): the other checks see the final id
RESET ROLE;
DO $$
DECLARE
  v_first name;
BEGIN
  SELECT tgname INTO v_first
    FROM pg_trigger
   WHERE tgrelid = 'public.wishs'::regclass
     AND NOT tgisinternal
     AND tgtype & 2 = 2   -- BEFORE
     AND tgtype & 4 = 4   -- INSERT
   ORDER BY tgname
   LIMIT 1;
  IF v_first IS DISTINCT FROM 'assign_wish_id' THEN
    RAISE EXCEPTION 'FAIL the first BEFORE INSERT trigger of wishs is %, expected assign_wish_id', v_first;
  END IF;
  RAISE NOTICE 'ok   assign_wish_id runs first';
END $$;

ROLLBACK;
