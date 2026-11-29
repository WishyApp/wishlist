-- Members of a wishlist shown to its readers, and order of the wishlists of a
-- collaborator (20261129140000_collaborators_for_wishlist_readers).
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

-- Functions created by postgres have no EXECUTE for PUBLIC by default
-- (20261012110000_restrict_anon_privileges): the helpers below are called
-- after switching role. Rolled back with the rest.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

-- Expects the number of rows a SELECT returns, with the current role.
CREATE FUNCTION pg_temp.expect_count(label text, statement text, expected int)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  n int;
BEGIN
  EXECUTE statement INTO n;
  IF n <> expected THEN
    RAISE EXCEPTION 'FAIL %: % row(s), expected %', label, n, expected;
  END IF;
  RAISE NOTICE 'ok   % (% row(s))', label, n;
END $$;

CREATE FUNCTION pg_temp.act_as(user_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', user_id::text, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
END $$;

-- Order of the wishlists of a user, as the app sorts them: "<id>" joined by
-- spaces. Read as postgres.
CREATE FUNCTION pg_temp.order_of(p_user_id uuid)
RETURNS text LANGUAGE sql SECURITY DEFINER AS $$
  SELECT string_agg(id::text, ' ' ORDER BY o, id)
  FROM (
    SELECT wl.id, wl."order" AS o FROM public.wishlists wl
    WHERE wl.id_owner = p_user_id AND wl.deleted_at IS NULL
    UNION ALL
    SELECT c.wishlist_id, c."order" FROM public.wishlist_collaborators c
    WHERE c.user_id = p_user_id AND c.status = 'accepted'
  ) s;
$$;

CREATE FUNCTION pg_temp.expect_order(label text, p_user_id uuid, expected text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  got text := pg_temp.order_of(p_user_id);
BEGIN
  IF got IS DISTINCT FROM expected THEN
    RAISE EXCEPTION 'FAIL %: "%", expected "%"', label, got, expected;
  END IF;
  RAISE NOTICE 'ok   % (%)', label, got;
END $$;

-- Fixtures:
--   O (..a0): owner of 950401 (public, collaborative), 950402 (private,
--     collaborative) and 950403 (personal).
--   E (..e0): accepted collaborator of 950401 and 950402, owner of 950404 and
--     950405.
--   P (..f0): pending invitee of 950401, owner of 950406.
--   X (..10): no relation.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-c500-0000000000a0'),
  ('00000000-0000-4000-c500-0000000000e0'),
  ('00000000-0000-4000-c500-0000000000f0'),
  ('00000000-0000-4000-c500-000000000010');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-c500-0000000000a0', 'cread_o'),
  ('00000000-0000-4000-c500-0000000000e0', 'cread_e'),
  ('00000000-0000-4000-c500-0000000000f0', 'cread_p'),
  ('00000000-0000-4000-c500-000000000010', 'cread_x');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility, "order") VALUES
  (950401, 'Public shared',  '00000000-0000-4000-c500-0000000000a0', '#FFFFFF', '00000000-0000-4000-c500-0000000000a0', 'public',  0),
  (950402, 'Private shared', '00000000-0000-4000-c500-0000000000a0', '#FFFFFF', '00000000-0000-4000-c500-0000000000a0', 'private', 1),
  (950403, 'O personal',     '00000000-0000-4000-c500-0000000000a0', '#FFFFFF', '00000000-0000-4000-c500-0000000000a0', 'private', 2),
  (950404, 'E first',        '00000000-0000-4000-c500-0000000000e0', '#FFFFFF', '00000000-0000-4000-c500-0000000000e0', 'private', 0),
  (950405, 'E second',       '00000000-0000-4000-c500-0000000000e0', '#FFFFFF', '00000000-0000-4000-c500-0000000000e0', 'private', 1),
  (950406, 'P only',         '00000000-0000-4000-c500-0000000000f0', '#FFFFFF', '00000000-0000-4000-c500-0000000000f0', 'private', 0);
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, invited_by) VALUES
  (950401, '00000000-0000-4000-c500-0000000000e0', 'pending', '00000000-0000-4000-c500-0000000000a0'),
  (950402, '00000000-0000-4000-c500-0000000000e0', 'pending', '00000000-0000-4000-c500-0000000000a0'),
  (950401, '00000000-0000-4000-c500-0000000000f0', 'pending', '00000000-0000-4000-c500-0000000000a0');


-- Accepting puts the wishlist after the user's other ones
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000e0');
SELECT public.respond_to_invitation(950401, true);
SELECT public.respond_to_invitation(950402, true);
SELECT pg_temp.expect_order('accepted wishlists come last', '00000000-0000-4000-c500-0000000000e0',
  '950404 950405 950401 950402');


-- Readers of a wishlist read its members
SELECT pg_temp.act_as('00000000-0000-4000-c500-000000000010');
SELECT pg_temp.expect_count('stranger reads the accepted member of a public wishlist, not the pending one',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950401$q$, 1);
SELECT pg_temp.expect_count('stranger reads that member''s profile',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c500-0000000000e0'$q$, 1);
SELECT pg_temp.expect_count('stranger does not read the pending invitee''s profile',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c500-0000000000f0'$q$, 0);
SELECT pg_temp.expect_count('stranger reads no member of a private wishlist',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950402$q$, 0);
SELECT pg_temp.expect_count('the public collaborative wishlists of a member, as the profile screen asks',
  $q$SELECT count(*) FROM public.wishlist_collaborators c JOIN public.wishlists wl ON wl.id = c.wishlist_id
      WHERE c.user_id = '00000000-0000-4000-c500-0000000000e0' AND wl.visibility = 'public'$q$, 1);

SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000e0');
SELECT pg_temp.expect_count('member still reads the pending invitation',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950401$q$, 2);


-- Reordering
SELECT public.reorder_my_wishlists(ARRAY[950402, 950404, 950401, 950405, 950403]::bigint[]);
SELECT pg_temp.expect_order('collaborator reorders owned and collaborative wishlists',
  '00000000-0000-4000-c500-0000000000e0', '950402 950404 950401 950405');
SELECT pg_temp.expect_order('the owner''s order is untouched, and a list of the owner is ignored',
  '00000000-0000-4000-c500-0000000000a0', '950401 950402 950403');

SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000f0');
SELECT public.reorder_my_wishlists(ARRAY[950401, 950406]::bigint[]);
SELECT pg_temp.expect_count('a pending invitation gets no order',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950401 AND user_id = '00000000-0000-4000-c500-0000000000f0' AND "order" = 0$q$, 1);
SELECT pg_temp.expect_order('the invitee''s own list moves', '00000000-0000-4000-c500-0000000000f0', '950406');
SELECT pg_temp.expect_count('own list at position 1',
  $q$SELECT count(*) FROM public.wishlists WHERE id = 950406 AND "order" = 1$q$, 1);

SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000a0');
SELECT public.reorder_my_wishlists(ARRAY[950403, 950401, 950402]::bigint[]);
SELECT pg_temp.expect_order('owner reorders their wishlists', '00000000-0000-4000-c500-0000000000a0',
  '950403 950401 950402');
SELECT pg_temp.expect_count('members joining touch the wishlist without dating it nor logging it',
  $q$SELECT count(*) FROM public.wishlists WHERE id = 950401 AND updated_at = created_at$q$, 1);
SELECT pg_temp.expect_count('a reorder is not activity',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE action = 'wishlist_updated' AND wishlist_id IN (950401, 950402, 950403)$q$, 0);



-- A member who leaves a private collaborative wishlist keeps reading what
-- they received from it, and nothing else of it
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000a0');
INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by) VALUES
  (960401, 'Received',     '', 950402, '00000000-0000-4000-c500-0000000000a0'),
  (960402, 'Not received', '', 950402, '00000000-0000-4000-c500-0000000000a0');
SELECT public.complete_wish(960401, 1, '2026-11-20');
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000e0');
SELECT public.leave_wishlist(950402);
SELECT pg_temp.expect_count('former member reads the received wish with its wishlist and owner, as the Received screen asks',
  $q$SELECT count(*) FROM public.user_completed_wishs c
       JOIN public.wishs w ON w.id = c.wish_id
       JOIN public.wishlists wl ON wl.id = w.wishlist_id
       JOIN public.profiles p ON p.id = wl.id_owner
      WHERE c.user_id = '00000000-0000-4000-c500-0000000000e0'$q$, 1);
SELECT pg_temp.expect_count('former member does not read the other wishes',
  $q$SELECT count(*) FROM public.wishs WHERE id = 960402$q$, 0);

ROLLBACK;
