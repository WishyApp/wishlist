-- Received wishes of a collaborative wishlist are received by all its members
-- (20261129130000_shared_completed_wishes).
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

-- Back to postgres, without a user behind the statements.
CREATE FUNCTION pg_temp.as_postgres()
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'postgres', true);
  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claims', '', true);
END $$;

-- Rows of a received wish: "<user suffix>:<quantity>:<day>:<completed_by suffix>",
-- sorted, read as postgres.
CREATE FUNCTION pg_temp.received(p_wish_id bigint)
RETURNS text LANGUAGE sql SECURITY DEFINER AS $$
  SELECT COALESCE(string_agg(
    format('%s:%s:%s:%s', right(user_id::text, 2), quantity, completed_at,
           COALESCE(right(completed_by::text, 2), '-')),
    ' ' ORDER BY user_id), '')
  FROM public.user_completed_wishs
  WHERE wish_id = p_wish_id;
$$;

CREATE FUNCTION pg_temp.expect_received(label text, p_wish_id bigint, expected text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  got text := pg_temp.received(p_wish_id);
BEGIN
  IF got <> expected THEN
    RAISE EXCEPTION 'FAIL %: "%", expected "%"', label, got, expected;
  END IF;
  RAISE NOTICE 'ok   % (%)', label, got;
END $$;

-- Fixtures:
--   O (..a0): owner of 950301 (collaborative), 950302 (personal) and 950303
--     (collaborative, archived later).
--   E (..e0): accepted collaborator of 950301 and 950303.
--   P (..f0): pending invitee of 950301, accepts later.
--   X (..10): no relation.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-c400-0000000000a0'),
  ('00000000-0000-4000-c400-0000000000e0'),
  ('00000000-0000-4000-c400-0000000000f0'),
  ('00000000-0000-4000-c400-000000000010');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-c400-0000000000a0', 'crecv_o'),
  ('00000000-0000-4000-c400-0000000000e0', 'crecv_e'),
  ('00000000-0000-4000-c400-0000000000f0', 'crecv_p'),
  ('00000000-0000-4000-c400-000000000010', 'crecv_x');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (950301, 'Housewarming', '00000000-0000-4000-c400-0000000000a0', '#FFFFFF', '00000000-0000-4000-c400-0000000000a0', 'public'),
  (950302, 'O personal',   '00000000-0000-4000-c400-0000000000a0', '#FFFFFF', '00000000-0000-4000-c400-0000000000a0', 'private'),
  (950303, 'Birth',        '00000000-0000-4000-c400-0000000000a0', '#FFFFFF', '00000000-0000-4000-c400-0000000000a0', 'private');
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, responded_at, invited_by) VALUES
  (950301, '00000000-0000-4000-c400-0000000000e0', 'accepted', now(), '00000000-0000-4000-c400-0000000000a0'),
  (950301, '00000000-0000-4000-c400-0000000000f0', 'pending',  NULL,  '00000000-0000-4000-c400-0000000000a0'),
  (950303, '00000000-0000-4000-c400-0000000000e0', 'accepted', now(), '00000000-0000-4000-c400-0000000000a0');
INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by, quantity) VALUES
  (960301, 'Toaster', '', 950301, '00000000-0000-4000-c400-0000000000a0', 3),
  (960302, 'Lamp',    '', 950301, '00000000-0000-4000-c400-0000000000a0', 1),
  (960303, 'Book',    '', 950302, '00000000-0000-4000-c400-0000000000a0', 1),
  (960304, 'Stroller','', 950303, '00000000-0000-4000-c400-0000000000a0', 1);


-- Marking as received
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000e0');
SELECT public.complete_wish(960301, 1, '2026-11-20');
SELECT pg_temp.expect_received('received by the owner and the member, not the invitee', 960301,
  'a0:1:2026-11-20:e0 e0:1:2026-11-20:e0');
SELECT pg_temp.expect_count('member reads their own received row',
  $q$SELECT count(*) FROM public.user_completed_wishs WHERE wish_id = 960301 AND user_id = '00000000-0000-4000-c400-0000000000e0'$q$, 1);

SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000a0');
SELECT public.complete_wish(960301, 1, '2026-11-10');
SELECT pg_temp.expect_received('received again: quantity added, later day kept', 960301,
  'a0:2:2026-11-20:a0 e0:2:2026-11-20:a0');
SELECT pg_temp.expect_count('logged twice, by each member',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE action = 'wish_completed' AND wish_id = 960301$q$, 2);
SELECT pg_temp.expect_error('quantity below 1 refused',
  $q$SELECT public.complete_wish(960302, 0)$q$, 'at least 1');

SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000f0');
SELECT pg_temp.expect_error('a pending invitee does not mark a wish as received',
  $q$SELECT public.complete_wish(960302, 1)$q$, 'not a member');
SELECT pg_temp.act_as('00000000-0000-4000-c400-000000000010');
SELECT pg_temp.expect_error('a stranger does not mark a wish as received',
  $q$SELECT public.complete_wish(960302, 1)$q$, 'not a member');


-- Direct writes refused on a collaborative wishlist, unchanged elsewhere
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000a0');
SELECT pg_temp.expect_error('direct insert refused on a collaborative wishlist',
  $q$INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity)
     VALUES ('00000000-0000-4000-c400-0000000000a0', 960302, 950301, 1)$q$,
  'row-level security');
SELECT pg_temp.expect_rows('direct update refused on a collaborative wishlist',
  $q$UPDATE public.user_completed_wishs SET quantity = 9 WHERE wish_id = 960301 AND user_id = '00000000-0000-4000-c400-0000000000a0'$q$, 0);
SELECT pg_temp.expect_rows('direct delete refused on a collaborative wishlist',
  $q$DELETE FROM public.user_completed_wishs WHERE wish_id = 960301 AND user_id = '00000000-0000-4000-c400-0000000000a0'$q$, 0);
SELECT pg_temp.expect_rows('direct insert still works on a personal wishlist',
  $q$INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity)
     VALUES ('00000000-0000-4000-c400-0000000000a0', 960303, 950302, 1)$q$, 1);
SELECT pg_temp.expect_received('completed by the user of a direct insert', 960303,
  'a0:1:' || public.paris_today() || ':a0');
SELECT pg_temp.expect_rows('direct update still works on a personal wishlist',
  $q$UPDATE public.user_completed_wishs SET quantity = 1 WHERE wish_id = 960303$q$, 1);
SELECT public.complete_wish(960303, 1, '2026-11-01');
SELECT pg_temp.expect_received('the functions work on a personal wishlist too', 960303,
  'a0:2:' || GREATEST(public.paris_today(), DATE '2026-11-01') || ':a0');


-- Changing a received wish changes every member's row
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000e0');
SELECT public.update_completed_wish(960301, p_quantity => 3);
SELECT public.update_completed_wish(960301, p_completed_at => '2026-11-25');
SELECT pg_temp.expect_received('quantity and day changed for both members', 960301,
  'a0:3:2026-11-25:a0 e0:3:2026-11-25:a0');
SELECT pg_temp.expect_error('changing a wish not received is refused',
  $q$SELECT public.update_completed_wish(960302, 1)$q$, 'not found for current user');


-- Uncompleting puts it back for everyone
SELECT public.uncomplete_wish(960301);
SELECT pg_temp.expect_received('uncompleted for both members', 960301, '');
SELECT pg_temp.expect_count('uncomplete logged',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE action = 'wish_restored' AND wish_id = 960301
       AND metadata ->> 'wish_name' = 'Toaster'$q$, 1);


-- A member who joins later does not receive the wishes already received
SELECT public.complete_wish(960301, 1, '2026-11-26');
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000f0');
SELECT public.respond_to_invitation(950301, true);
SELECT pg_temp.expect_received('late member did not receive it', 960301,
  'a0:1:2026-11-26:e0 e0:1:2026-11-26:e0');


-- A member who leaves keeps their received wish, and only changes their row
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000e0');
SELECT public.leave_wishlist(950301);
SELECT pg_temp.expect_received('former member keeps the received wish', 960301,
  'a0:1:2026-11-26:e0 e0:1:2026-11-26:e0');
SELECT public.update_completed_wish(960301, p_quantity => 2);
SELECT pg_temp.expect_received('former member changes their own row only', 960301,
  'a0:1:2026-11-26:e0 e0:2:2026-11-26:e0');
SELECT public.uncomplete_wish(960301);
SELECT pg_temp.expect_received('former member uncompletes their own row only', 960301,
  'a0:1:2026-11-26:e0');


-- No restore to another wishlist from an archived collaborative wishlist
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000a0');
SELECT public.complete_wish(960304, 1, '2026-11-27');
SELECT pg_temp.as_postgres();
UPDATE public.wishlists SET deleted_at = now() WHERE id = 950303;
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000a0');
SELECT pg_temp.expect_error('restore refused for a wish of a collaborative wishlist',
  $q$SELECT public.restore_completed_wish(960304, 950302)$q$,
  'cannot be restored to another wishlist');
SELECT pg_temp.expect_received('nothing changed', 960304,
  'a0:1:2026-11-27:a0 e0:1:2026-11-27:a0');


-- Home card "stale wishlist": the wishlists the user is a member of
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000f0');
SELECT pg_temp.expect_count('new member gets the collaborative wishlist',
  $q$SELECT count(*) FROM public.get_my_wishlists_last_activity() WHERE wishlist_id = 950301$q$, 1);
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000e0');
SELECT pg_temp.expect_count('former member does not, nor the archived wishlist',
  $q$SELECT count(*) FROM public.get_my_wishlists_last_activity() WHERE wishlist_id IN (950301, 950303)$q$, 0);
SELECT pg_temp.act_as('00000000-0000-4000-c400-0000000000a0');
SELECT pg_temp.expect_count('owner gets their active wishlists',
  $q$SELECT count(*) FROM public.get_my_wishlists_last_activity() WHERE wishlist_id IN (950301, 950302, 950303)$q$, 2);

ROLLBACK;
