-- Members of a wishlist shown to its readers, and order of the wishlists of a
-- collaborator (20261204140000_collaborators_for_wishlist_readers).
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
    SELECT mo.wishlist_id, mo."order" FROM public.wishlist_member_orders mo
    JOIN public.wishlist_collaborators c
      ON c.wishlist_id = mo.wishlist_id AND c.user_id = mo.user_id AND c.status = 'accepted'
    JOIN public.wishlists wl ON wl.id = mo.wishlist_id AND wl.deleted_at IS NULL
    WHERE mo.user_id = p_user_id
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

-- Expects a statement to fail with a message matching a LIKE pattern.
CREATE FUNCTION pg_temp.expect_error(label text, statement text, pattern text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  failed boolean := false;
BEGIN
  BEGIN
    EXECUTE statement;
  EXCEPTION WHEN others THEN
    failed := true;
    IF SQLERRM NOT LIKE pattern THEN
      RAISE EXCEPTION 'FAIL %: error "%", expected "%"', label, SQLERRM, pattern;
    END IF;
  END;
  IF NOT failed THEN
    RAISE EXCEPTION 'FAIL %: no error, expected "%"', label, pattern;
  END IF;
  RAISE NOTICE 'ok   % (error)', label;
END $$;

-- Counts the updates of collaborator rows (the touches of section 4).
CREATE TABLE public.test_collaborator_touches (wishlist_id bigint, user_id uuid);
CREATE FUNCTION public.test_count_collaborator_touch()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  INSERT INTO public.test_collaborator_touches VALUES (NEW.wishlist_id, NEW.user_id);
  RETURN NULL;
END $$;
CREATE TRIGGER test_count_collaborator_touch
  AFTER UPDATE ON public.wishlist_collaborators
  FOR EACH ROW
  WHEN (OLD.status = NEW.status AND OLD.role = NEW.role)
  EXECUTE FUNCTION public.test_count_collaborator_touch();
GRANT SELECT ON public.test_collaborator_touches TO authenticated;

-- Fixtures:
--   O (..a0): owner of 950401 (public, collaborative), 950402 (private,
--     collaborative) and 950403 (personal).
--   E (..e0): accepted collaborator of 950401 and 950402, owner of 950404 and
--     950405.
--   P (..f0): pending invitee of 950401, owner of 950406.
--   X (..10): no relation.
--   Y (..20), Z (..30): join 950402 later.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-c500-0000000000a0'),
  ('00000000-0000-4000-c500-0000000000e0'),
  ('00000000-0000-4000-c500-0000000000f0'),
  ('00000000-0000-4000-c500-000000000010'),
  ('00000000-0000-4000-c500-000000000020'),
  ('00000000-0000-4000-c500-000000000030');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-c500-0000000000a0', 'cread_o'),
  ('00000000-0000-4000-c500-0000000000e0', 'cread_e'),
  ('00000000-0000-4000-c500-0000000000f0', 'cread_p'),
  ('00000000-0000-4000-c500-000000000010', 'cread_x'),
  ('00000000-0000-4000-c500-000000000020', 'cread_y'),
  ('00000000-0000-4000-c500-000000000030', 'cread_z');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility, "order") VALUES
  (950401, 'Public shared',  '00000000-0000-4000-c500-0000000000a0', '#FFFFFF', '00000000-0000-4000-c500-0000000000a0', 'public',  0),
  (950402, 'Private shared', '00000000-0000-4000-c500-0000000000a0', '#FFFFFF', '00000000-0000-4000-c500-0000000000a0', 'private', 1),
  (950403, 'O personal',     '00000000-0000-4000-c500-0000000000a0', '#FFFFFF', '00000000-0000-4000-c500-0000000000a0', 'private', 2),
  (950404, 'E first',        '00000000-0000-4000-c500-0000000000e0', '#FFFFFF', '00000000-0000-4000-c500-0000000000e0', 'private', 0),
  (950405, 'E second',       '00000000-0000-4000-c500-0000000000e0', '#FFFFFF', '00000000-0000-4000-c500-0000000000e0', 'private', 1),
  (950406, 'P only',         '00000000-0000-4000-c500-0000000000f0', '#FFFFFF', '00000000-0000-4000-c500-0000000000f0', 'private', 0),
  (950407, 'O later',        '00000000-0000-4000-c500-0000000000a0', '#FFFFFF', '00000000-0000-4000-c500-0000000000a0', 'private', 3);
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, invited_by) VALUES
  (950401, '00000000-0000-4000-c500-0000000000e0', 'pending', '00000000-0000-4000-c500-0000000000a0'),
  (950402, '00000000-0000-4000-c500-0000000000e0', 'pending', '00000000-0000-4000-c500-0000000000a0'),
  (950401, '00000000-0000-4000-c500-0000000000f0', 'pending', '00000000-0000-4000-c500-0000000000a0');


-- Accepting puts the wishlist after the user's other ones
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000e0');
SELECT pg_temp.expect_error('a malformed answer does not decline the invitation',
  $q$SELECT public.respond_to_invitation(950401, NULL)$q$, 'p_accept must be true or false');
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
  '00000000-0000-4000-c500-0000000000a0', '950401 950402 950403 950407');

SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000f0');
SELECT public.reorder_my_wishlists(ARRAY[950401, 950406]::bigint[]);
SELECT pg_temp.expect_count('a pending invitation gets no order',
  $q$SELECT count(*) FROM public.wishlist_member_orders WHERE wishlist_id = 950401$q$, 0);
SELECT pg_temp.expect_order('the invitee''s own list moves', '00000000-0000-4000-c500-0000000000f0', '950406');
SELECT pg_temp.expect_count('own list at position 1',
  $q$SELECT count(*) FROM public.wishlists WHERE id = 950406 AND "order" = 1$q$, 1);

SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000a0');
SELECT public.reorder_my_wishlists(ARRAY[950403, 950401, 950402, 950407]::bigint[]);
SELECT pg_temp.expect_order('owner reorders their wishlists', '00000000-0000-4000-c500-0000000000a0',
  '950403 950401 950402 950407');
SELECT pg_temp.expect_count('members joining touch the wishlist without dating it nor logging it',
  $q$SELECT count(*) FROM public.wishlists WHERE id = 950401 AND updated_at = created_at$q$, 1);
SELECT pg_temp.expect_count('a reorder is not activity',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE action = 'wishlist_updated' AND wishlist_id IN (950401, 950402, 950403)$q$, 0);
SELECT pg_temp.expect_count('a reorder and the touches of the wishlist do not touch its members',
  $q$SELECT count(*) FROM public.test_collaborator_touches$q$, 0);

SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000e0');
SELECT pg_temp.expect_count('a member reads their own order only',
  $q$SELECT count(*) FROM public.wishlist_member_orders$q$, 2);
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000a0');
SELECT pg_temp.expect_count('the owner does not read the order of their members',
  $q$SELECT count(*) FROM public.wishlist_member_orders$q$, 0);



-- A member who leaves a private collaborative wishlist keeps reading what
-- they received from it, and nothing else of it
-- Wishes written as postgres: the ids of the app's are the database's
-- (20261204110000).
RESET ROLE;
INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by) VALUES
  (960401, 'Received',     '', 950402, '00000000-0000-4000-c500-0000000000a0'),
  (960402, 'Not received', '', 950402, '00000000-0000-4000-c500-0000000000a0');
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000a0');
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
SELECT pg_temp.expect_count('a member who goes loses their order',
  $q$SELECT count(*) FROM public.wishlist_member_orders WHERE wishlist_id = 950402$q$, 0);


-- A member who adds a wish and goes stays readable by the members of the
-- wishlist ("Added by"); a former member does not read who joined after them
RESET ROLE;
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, invited_by) VALUES
  (950402, '00000000-0000-4000-c500-000000000030', 'pending', '00000000-0000-4000-c500-0000000000a0');
SELECT pg_temp.act_as('00000000-0000-4000-c500-000000000030');
SELECT public.respond_to_invitation(950402, true);
INSERT INTO public.wishs (name, description, wishlist_id, updated_by) VALUES
  ('Added by Z', '', 950402, '00000000-0000-4000-c500-000000000030');
SELECT public.leave_wishlist(950402);

RESET ROLE;
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, invited_by) VALUES
  (950402, '00000000-0000-4000-c500-000000000020', 'pending', '00000000-0000-4000-c500-0000000000a0');
SELECT pg_temp.act_as('00000000-0000-4000-c500-000000000020');
SELECT pg_temp.expect_count('an invitee does not read the author of a wish',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c500-000000000030'$q$, 0);
SELECT public.respond_to_invitation(950402, true);
SELECT pg_temp.expect_count('a member reads the author of a wish who left',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c500-000000000030'$q$, 1);

SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000e0');
SELECT pg_temp.expect_count('former member does not read a member who joined after them',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950402$q$, 0);
SELECT pg_temp.expect_count('nor their profile',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c500-000000000020'$q$, 0);
SELECT pg_temp.expect_count('former member reads their own row of the received wish only, not the others''',
  $q$SELECT count(*) FROM public.user_completed_wishs WHERE wish_id = 960401$q$, 1);
SELECT pg_temp.expect_count('former member still knows the wishlist has members, without reading them',
  $q$SELECT count(*) FROM public.user_completed_wishs c
       JOIN public.wishs w ON w.id = c.wish_id
       JOIN public.wishlists wl ON wl.id = w.wishlist_id
      WHERE c.user_id = '00000000-0000-4000-c500-0000000000e0'
        AND public.has_accepted_collaborators(wl)$q$, 1);
-- As an RPC, with a row built by hand
SELECT pg_temp.act_as('00000000-0000-4000-c500-000000000010');
SELECT pg_temp.expect_count('a stranger learns nothing of a wishlist they cannot read',
  $q$SELECT count(*) WHERE public.has_accepted_collaborators(jsonb_populate_record(NULL::public.wishlists, '{"id": 950402}'))$q$, 0);
SELECT pg_temp.act_as('00000000-0000-4000-c500-000000000020');
SELECT pg_temp.expect_count('a member gets the same answer through the RPC',
  $q$SELECT count(*) WHERE public.has_accepted_collaborators(jsonb_populate_record(NULL::public.wishlists, '{"id": 950402}'))$q$, 1);
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000e0');
SELECT pg_temp.act_as('00000000-0000-4000-c500-000000000020');
SELECT pg_temp.expect_count('a member reads every row of a received wish of the wishlist',
  $q$SELECT count(*) FROM public.user_completed_wishs WHERE wish_id = 960401$q$, 2);
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000e0');


-- The members follow the changes of the wishlist; archiving it cancels its
-- invitations
SELECT public.reorder_my_wishlists(ARRAY[950404, 950405, 950401]::bigint[]);
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000f0');
SELECT public.respond_to_invitation(950401, false);
RESET ROLE;
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, invited_by) VALUES
  (950401, '00000000-0000-4000-c500-0000000000f0', 'pending', '00000000-0000-4000-c500-0000000000a0'),
  (950407, '00000000-0000-4000-c500-0000000000e0', 'pending', '00000000-0000-4000-c500-0000000000a0');
SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000a0');
SELECT public.remove_collaborator(950402, '00000000-0000-4000-c500-000000000020');
SELECT pg_temp.expect_count('nor does a removal or a declined invitation log a change of the wishlist',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE action = 'wishlist_updated'$q$, 0);

UPDATE public.wishlists SET name = 'Public shared renamed' WHERE id = 950401;
SELECT pg_temp.expect_count('a renamed wishlist touches its members, not its invitees',
  $q$SELECT count(*) FROM public.test_collaborator_touches WHERE wishlist_id = 950401$q$, 1);
UPDATE public.wishlists SET deleted_at = now() WHERE id = 950401;
SELECT pg_temp.expect_count('an archived wishlist cancels its pending invitations',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950401 AND status = 'pending'$q$, 0);
SELECT pg_temp.expect_count('and touches its members',
  $q$SELECT count(*) FROM public.test_collaborator_touches WHERE wishlist_id = 950401$q$, 2);

SELECT pg_temp.act_as('00000000-0000-4000-c500-0000000000e0');
SELECT public.respond_to_invitation(950407, true);
SELECT pg_temp.expect_count('an archived wishlist keeps no place in the order',
  $q$SELECT count(*) FROM public.wishlist_member_orders WHERE wishlist_id = 950407 AND "order" = 2$q$, 1);

ROLLBACK;
