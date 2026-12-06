-- Activity log of a wishlist and author of a wish
-- (20261204120000_wishlist_activities).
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

-- The id of the wish named [p_name], read as postgres: the database picks the
-- id of a wish the app creates (check_wish_id, 20261204110000).
CREATE FUNCTION pg_temp.wish_id(p_name text)
RETURNS bigint LANGUAGE sql SECURITY DEFINER AS $$
  SELECT id FROM public.wishs WHERE name = p_name;
$$;

-- Number of log rows of a wishlist for an action, actor and target.
CREATE FUNCTION pg_temp.logged(p_wishlist_id bigint, p_action text, p_actor uuid, p_target uuid DEFAULT NULL)
RETURNS int LANGUAGE sql AS $$
  SELECT count(*)::int FROM public.wishlist_activities
  WHERE wishlist_id = p_wishlist_id
    AND action::text = p_action
    AND actor_id IS NOT DISTINCT FROM p_actor
    AND target_user_id IS NOT DISTINCT FROM p_target;
$$;

-- Fixtures:
--   O: owner, friend of E and P. E: becomes a member. P: invited, declines.
--   X: no relation, books a wish of the public collaborative wishlist.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-c300-0000000000a0'),
  ('00000000-0000-4000-c300-0000000000e0'),
  ('00000000-0000-4000-c300-0000000000f0'),
  ('00000000-0000-4000-c300-000000000010');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-c300-0000000000a0', 'clog_o'),
  ('00000000-0000-4000-c300-0000000000e0', 'clog_e'),
  ('00000000-0000-4000-c300-0000000000f0', 'clog_p'),
  ('00000000-0000-4000-c300-000000000010', 'clog_x');
INSERT INTO public.friendships (requester_id, receiver_id, status) VALUES
  ('00000000-0000-4000-c300-0000000000a0', '00000000-0000-4000-c300-0000000000e0', 'accepted'),
  ('00000000-0000-4000-c300-0000000000a0', '00000000-0000-4000-c300-0000000000f0', 'accepted');

-- Fixtures inserted without a user: not logged.
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (950201, 'Fixture', '00000000-0000-4000-c300-0000000000a0', '#FFFFFF', '00000000-0000-4000-c300-0000000000a0', 'public');
INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by) VALUES
  (960201, 'Fixture wish', '', 950201, '00000000-0000-4000-c300-0000000000a0');
SELECT pg_temp.expect_count('statements without a user are not logged',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950201$q$, 0);
SELECT pg_temp.expect_count('a wish inserted without a user belongs to the owner',
  $q$SELECT count(*) FROM public.wishs WHERE id = 960201 AND created_by = '00000000-0000-4000-c300-0000000000a0'$q$, 1);


-- As O: creates a wishlist, invites E and P
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (950202, 'Housewarming', '00000000-0000-4000-c300-0000000000a0', '#FFFFFF', '00000000-0000-4000-c300-0000000000a0', 'public');
SELECT pg_temp.expect_count('wishlist creation logged with its name',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202 AND action = 'wishlist_created'
       AND actor_id = '00000000-0000-4000-c300-0000000000a0' AND metadata ->> 'name' = 'Housewarming'$q$, 1);
SELECT public.invite_collaborators(950202, ARRAY['00000000-0000-4000-c300-0000000000e0'::uuid, '00000000-0000-4000-c300-0000000000f0'::uuid]);
SELECT pg_temp.expect_count('two invitations logged',
  $q$SELECT pg_temp.logged(950202, 'collaborator_invited', '00000000-0000-4000-c300-0000000000a0', '00000000-0000-4000-c300-0000000000e0')
          + pg_temp.logged(950202, 'collaborator_invited', '00000000-0000-4000-c300-0000000000a0', '00000000-0000-4000-c300-0000000000f0')$q$, 2);
UPDATE public.wishlists SET "order" = 4, updated_by = '00000000-0000-4000-c300-0000000000a0' WHERE id = 950202;
SELECT pg_temp.expect_count('reordering is not logged',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202 AND action = 'wishlist_updated'$q$, 0);
SELECT pg_temp.expect_error('a client cannot write the log',
  $q$INSERT INTO public.wishlist_activities (wishlist_id, action) VALUES (950202, 'wish_created')$q$,
  'permission denied');
SELECT pg_temp.expect_error('nor through the function that writes it',
  $q$SELECT public.log_wishlist_activity(950202, 'wish_created')$q$,
  'permission denied');


-- As P: declines. As E: accepts, adds, edits and deletes wishes, renames
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000f0');
SELECT pg_temp.expect_count('invitee reads no log',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202$q$, 0);
SELECT public.respond_to_invitation(950202, false);

SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000e0');
SELECT public.respond_to_invitation(950202, true);
INSERT INTO public.wishs (name, description, wishlist_id, updated_by, quantity, created_by) VALUES
  ('Toaster', '', 950202, '00000000-0000-4000-c300-0000000000e0', 2, '00000000-0000-4000-c300-0000000000a0');
SELECT pg_temp.expect_count('the author is the current user, whatever the app sends',
  $q$SELECT count(*) FROM public.wishs WHERE id = pg_temp.wish_id('Toaster') AND created_by = '00000000-0000-4000-c300-0000000000e0'$q$, 1);
UPDATE public.wishs SET name = 'Red toaster', price = 30, created_by = '00000000-0000-4000-c300-0000000000a0',
  updated_by = '00000000-0000-4000-c300-0000000000e0' WHERE id = pg_temp.wish_id('Toaster');
SELECT pg_temp.expect_count('the author cannot be changed',
  $q$SELECT count(*) FROM public.wishs WHERE id = pg_temp.wish_id('Red toaster') AND created_by = '00000000-0000-4000-c300-0000000000e0'$q$, 1);
UPDATE public.wishs SET updated_by = '00000000-0000-4000-c300-0000000000e0' WHERE id = pg_temp.wish_id('Red toaster');
UPDATE public.wishlists SET name = 'Our housewarming', updated_by = '00000000-0000-4000-c300-0000000000e0' WHERE id = 950202;
DELETE FROM public.wishs WHERE id = pg_temp.wish_id('Red toaster');

SELECT pg_temp.expect_count('decline logged as done by the invitee',
  $q$SELECT pg_temp.logged(950202, 'invitation_declined', '00000000-0000-4000-c300-0000000000f0', '00000000-0000-4000-c300-0000000000f0')$q$, 1);
SELECT pg_temp.expect_count('acceptance logged',
  $q$SELECT pg_temp.logged(950202, 'invitation_accepted', '00000000-0000-4000-c300-0000000000e0', '00000000-0000-4000-c300-0000000000e0')$q$, 1);
SELECT pg_temp.expect_count('wish creation logged with name and quantity',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE action = 'wish_created' AND wish_id IS NOT NULL
       AND actor_id = '00000000-0000-4000-c300-0000000000e0'
       AND metadata = '{"wish_name": "Toaster", "quantity": 2}'::jsonb$q$, 1);
SELECT pg_temp.expect_count('wish update logged once, with the changed fields only',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE action = 'wish_updated' AND wish_id IS NOT NULL
       AND metadata = '{"wish_name": "Red toaster", "fields": ["name", "price"]}'::jsonb$q$, 1);
SELECT pg_temp.expect_count('an update that changes nothing but updated_by is not logged',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202 AND action = 'wish_updated'$q$, 1);
SELECT pg_temp.expect_count('rename logged',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202 AND action = 'wishlist_updated'
       AND metadata = '{"name": "Our housewarming", "fields": ["name"]}'::jsonb$q$, 1);
SELECT pg_temp.expect_count('deleted wish keeps its id and name in the log',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE action = 'wish_deleted' AND wish_id IS NOT NULL
       AND wish_id = (SELECT a.wish_id FROM public.wishlist_activities a
                      WHERE a.action = 'wish_created' AND a.metadata ->> 'wish_name' = 'Toaster')
       AND metadata ->> 'wish_name' = 'Red toaster'$q$, 1);
SELECT pg_temp.expect_count('member reads the whole log',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202$q$, 9);


-- Bookings are never logged
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
INSERT INTO public.wishs (name, description, wishlist_id, updated_by) VALUES
  ('Lamp', '', 950202, '00000000-0000-4000-c300-0000000000a0');
SELECT pg_temp.act_as('00000000-0000-4000-c300-000000000010');
SELECT pg_temp.expect_count('stranger reads no log of a public wishlist',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202$q$, 0);
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (pg_temp.wish_id('Lamp'), '00000000-0000-4000-c300-000000000010', 1);
UPDATE public.wish_taken_by_user SET quantity = 1 WHERE wish_id = pg_temp.wish_id('Lamp');
DELETE FROM public.wish_taken_by_user WHERE wish_id = pg_temp.wish_id('Lamp');
SELECT pg_temp.as_postgres();
SELECT pg_temp.expect_count('nothing logged by the booker',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE actor_id = '00000000-0000-4000-c300-000000000010'$q$, 0);
SELECT pg_temp.expect_count('no log row mentions the booker',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202 AND created_at > now() - interval '1 hour'
       AND (target_user_id = '00000000-0000-4000-c300-000000000010' OR metadata::text LIKE '%c300-000000000010%')$q$, 0);


-- Leaving, removal, cancellation
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000e0');
SELECT public.leave_wishlist(950202);
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
SELECT public.invite_collaborators(950202, ARRAY['00000000-0000-4000-c300-0000000000f0'::uuid]);
SELECT public.remove_collaborator(950202, '00000000-0000-4000-c300-0000000000f0');
SELECT public.invite_collaborators(950202, ARRAY['00000000-0000-4000-c300-0000000000e0'::uuid]);
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000e0');
SELECT public.respond_to_invitation(950202, true);
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
SELECT public.remove_collaborator(950202, '00000000-0000-4000-c300-0000000000e0');
SELECT pg_temp.expect_count('left, cancelled and removed logged',
  $q$SELECT pg_temp.logged(950202, 'collaborator_left', '00000000-0000-4000-c300-0000000000e0', '00000000-0000-4000-c300-0000000000e0')
          + pg_temp.logged(950202, 'invitation_cancelled', '00000000-0000-4000-c300-0000000000a0', '00000000-0000-4000-c300-0000000000f0')
          + pg_temp.logged(950202, 'collaborator_removed', '00000000-0000-4000-c300-0000000000a0', '00000000-0000-4000-c300-0000000000e0')$q$, 3);
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000e0');
SELECT pg_temp.expect_count('former member no longer reads the log',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202$q$, 0);


-- Account deletion: the log stays, without the person
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
SELECT public.invite_collaborators(950202, ARRAY['00000000-0000-4000-c300-0000000000e0'::uuid]);
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000e0');
SELECT public.respond_to_invitation(950202, true);
INSERT INTO public.wishs (name, description, wishlist_id, updated_by) VALUES
  ('Added before leaving', '', 950202, '00000000-0000-4000-c300-0000000000e0');
-- The account is deleted as postgres, even with the user's claims still set
-- (the worst case: the Edge Function deleting accounts runs without them).
RESET ROLE;
ALTER TABLE public.wishs DISABLE TRIGGER set_wishs_updated_at;
UPDATE public.wishs SET updated_at = '2026-01-01T00:00:00Z' WHERE id = pg_temp.wish_id('Added before leaving');
ALTER TABLE public.wishs ENABLE TRIGGER set_wishs_updated_at;
DELETE FROM auth.users WHERE id = '00000000-0000-4000-c300-0000000000e0';
SELECT pg_temp.as_postgres();
SELECT pg_temp.expect_count('the wish of a deleted account stays, without author',
  $q$SELECT count(*) FROM public.wishs WHERE id = pg_temp.wish_id('Added before leaving') AND created_by IS NULL$q$, 1);
SELECT pg_temp.expect_count('losing its author is not activity of the wish',
  $q$SELECT count(*) FROM public.wishs WHERE id = pg_temp.wish_id('Added before leaving') AND updated_at = '2026-01-01T00:00:00Z'$q$, 1);
SELECT pg_temp.expect_count('the deleted account is gone from the log',
  $q$SELECT count(*) FROM public.wishlist_activities
      WHERE actor_id = '00000000-0000-4000-c300-0000000000e0' OR target_user_id = '00000000-0000-4000-c300-0000000000e0'$q$, 0);


-- Deleting a wishlist deletes its log, without logging its wishes
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
DELETE FROM public.wishlists WHERE id = 950202;
SELECT pg_temp.as_postgres();
SELECT pg_temp.expect_count('log of a deleted wishlist gone',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950202$q$, 0);

-- A member reads the log from the day they joined
SELECT pg_temp.as_postgres();
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (950203, 'Older list', '00000000-0000-4000-c300-0000000000a0', '#FFFFFF', '00000000-0000-4000-c300-0000000000a0', 'private');
INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by) VALUES
  (960205, 'Weekend in Rome', '', 950203, '00000000-0000-4000-c300-0000000000a0');
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-c300-0000000000b0');
INSERT INTO public.profiles (id, pseudo) VALUES ('00000000-0000-4000-c300-0000000000b0', 'clog_b');
INSERT INTO public.friendships (requester_id, receiver_id, status) VALUES
  ('00000000-0000-4000-c300-0000000000a0', '00000000-0000-4000-c300-0000000000b0', 'accepted');
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
DELETE FROM public.wishs WHERE id = 960205;
-- Logged a day before B joins
SELECT pg_temp.as_postgres();
UPDATE public.wishlist_activities SET created_at = now() - interval '1 day' WHERE wishlist_id = 950203;
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
SELECT public.invite_collaborators(950203, ARRAY['00000000-0000-4000-c300-0000000000b0'::uuid]);
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000b0');
SELECT public.respond_to_invitation(950203, true);
SELECT pg_temp.expect_count('a new member does not read what happened before they joined',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950203 AND action = 'wish_deleted'$q$, 0);
SELECT pg_temp.expect_count('they read from their joining on',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950203 AND action = 'invitation_accepted'$q$, 1);
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
SELECT pg_temp.expect_count('the owner reads all of it',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950203 AND action = 'wish_deleted'$q$, 1);

-- Archiving a wishlist holding a received wish keeps its log
SELECT pg_temp.as_postgres();
INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by) VALUES
  (960206, 'Received', '', 950203, '00000000-0000-4000-c300-0000000000a0'),
  (960207, 'Not received', '', 950203, '00000000-0000-4000-c300-0000000000a0');
INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id) VALUES
  ('00000000-0000-4000-c300-0000000000a0', 960206, 950203);
SELECT pg_temp.act_as('00000000-0000-4000-c300-0000000000a0');
SELECT public.delete_or_archive_wishlist(950203);
SELECT pg_temp.expect_count('archiving logs the wishes deleted and the archive, and keeps the log',
  $q$SELECT count(*) FROM public.wishlist_activities WHERE wishlist_id = 950203
       AND ((action = 'wish_deleted' AND wish_id = 960207)
         OR (action = 'wishlist_updated' AND metadata -> 'fields' = '["deleted_at"]'::jsonb))$q$, 2);

-- The log is not sent by Realtime
SELECT pg_temp.as_postgres();
SELECT pg_temp.expect_count('the log is not in the realtime publication',
  $q$SELECT count(*) FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND tablename = 'wishlist_activities'$q$, 0);

ROLLBACK;
