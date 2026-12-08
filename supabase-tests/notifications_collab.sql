-- Rules of the collaborative list notifications (20261208110000): invitation,
-- acceptance, and the grouping of wish additions (one row per recipient, actor
-- and wishlist while it is open, 10 minutes of quiet, 30 minutes at most).
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

-- Functions created by postgres have no EXECUTE for PUBLIC by default
-- (20261012110000_restrict_anon_privileges): the helpers below are called
-- after switching role. Rolled back with the rest.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

-- Runs statement, expects it to fail with the message (key) expected.
CREATE FUNCTION pg_temp.expect_error(label text, statement text, expected text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE EXCEPTION 'FAIL %: allowed, expected %', label, expected;
EXCEPTION WHEN OTHERS THEN
  IF SQLERRM LIKE 'FAIL %' THEN
    RAISE;
  END IF;
  IF SQLERRM <> expected THEN
    RAISE EXCEPTION 'FAIL %: error "%", expected %', label, SQLERRM, expected;
  END IF;
  RAISE NOTICE 'ok   % (%)', label, expected;
END $$;

CREATE FUNCTION pg_temp.expect_denied(label text, statement text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE EXCEPTION 'FAIL %: allowed, expected a denial', label;
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'ok   % (denied)', label;
END $$;

-- Expects the value of a SELECT returning one value, with the current role.
CREATE FUNCTION pg_temp.expect_value(label text, statement text, expected text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  v text;
BEGIN
  EXECUTE statement INTO v;
  IF v IS DISTINCT FROM expected THEN
    RAISE EXCEPTION 'FAIL %: %, expected %', label, coalesce(v, 'NULL'), coalesce(expected, 'NULL');
  END IF;
  RAISE NOTICE 'ok   % (%)', label, coalesce(v, 'NULL');
END $$;

CREATE FUNCTION pg_temp.act_as(user_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', user_id::text, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
END $$;

CREATE FUNCTION pg_temp.act_as_anon()
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'anon', true);
  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
END $$;

-- Runs statement, expects it to fail with the SQLSTATE given.
CREATE FUNCTION pg_temp.expect_state(label text, statement text, expected text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE EXCEPTION 'FAIL %: allowed, expected %', label, expected;
EXCEPTION WHEN OTHERS THEN
  IF SQLERRM LIKE 'FAIL %' THEN
    RAISE;
  END IF;
  IF SQLSTATE <> expected THEN
    RAISE EXCEPTION 'FAIL %: state % (%), expected %', label, SQLSTATE, SQLERRM, expected;
  END IF;
  RAISE NOTICE 'ok   % (%)', label, expected;
END $$;

-- Expects the number of rows returned by a SELECT count(*) statement.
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


-- Fixtures. B owns the wishlist 992100; C and D become members; A is a friend
-- who is invited and E has nothing to do with it.
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-e200-0000000000a1'), ('00000000-0000-4000-e200-0000000000b1'), ('00000000-0000-4000-e200-0000000000c1'), ('00000000-0000-4000-e200-0000000000d1'), ('00000000-0000-4000-e200-0000000000e1');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e200-0000000000a1', 'nc_a'), ('00000000-0000-4000-e200-0000000000b1', 'nc_b'), ('00000000-0000-4000-e200-0000000000c1', 'nc_c'), ('00000000-0000-4000-e200-0000000000d1', 'nc_d'), ('00000000-0000-4000-e200-0000000000e1', 'nc_e');
INSERT INTO public.friendships (requester_id, receiver_id, status) VALUES
  ('00000000-0000-4000-e200-0000000000b1', '00000000-0000-4000-e200-0000000000a1', 'accepted'),
  ('00000000-0000-4000-e200-0000000000b1', '00000000-0000-4000-e200-0000000000c1', 'accepted'),
  ('00000000-0000-4000-e200-0000000000b1', '00000000-0000-4000-e200-0000000000d1', 'accepted');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (992100, 'Holidays', '00000000-0000-4000-e200-0000000000b1', '#FFFFFF', '00000000-0000-4000-e200-0000000000b1', 'public'),
  (992101, 'Alone', '00000000-0000-4000-e200-0000000000e1', '#FFFFFF', '00000000-0000-4000-e200-0000000000e1', 'public');

-- 1. collab_invited for the invitee, once a day.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.invite_collaborators(992100, ARRAY['00000000-0000-4000-e200-0000000000a1'::uuid]);
RESET ROLE;
SELECT pg_temp.expect_count('collab_invited for the invitee',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e200-0000000000a1' AND type = 'collab_invited'
       AND data ->> 'actor_pseudo' = 'nc_b'
       AND data ->> 'wishlist_id' = '992100'
       AND data ->> 'wishlist_name' = 'Holidays'
       AND dedupe_key = '992100:' || public.paris_today()::text
       AND status = 'pending'$q$, 1);
SELECT pg_temp.expect_count('collab_invited: nobody else',
  $q$SELECT count(*) FROM public.notifications WHERE recipient_id <> '00000000-0000-4000-e200-0000000000a1'$q$, 0);

SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000a1');
SELECT public.respond_to_invitation(992100, false);
RESET ROLE;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.invite_collaborators(992100, ARRAY['00000000-0000-4000-e200-0000000000a1'::uuid]);
RESET ROLE;
SELECT pg_temp.expect_count('re-invite the same day does not notify again',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e200-0000000000a1' AND type = 'collab_invited'$q$, 1);

-- 2. collab_invitation_accepted for the owner.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000a1');
SELECT public.respond_to_invitation(992100, true);
RESET ROLE;
SELECT pg_temp.expect_count('collab_invitation_accepted for the owner',
  $q$SELECT count(*) FROM public.notifications n
     JOIN public.wishlist_activities a ON a.id = n.activity_id
     WHERE n.recipient_id = '00000000-0000-4000-e200-0000000000b1' AND n.type = 'collab_invitation_accepted'
       AND a.action = 'invitation_accepted'
       AND n.dedupe_key = a.id::text
       AND n.data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000a1'
       AND n.data ->> 'actor_pseudo' = 'nc_a'
       AND n.data ->> 'wishlist_id' = '992100'
       AND n.data ->> 'wishlist_name' = 'Holidays'$q$, 1);
SELECT pg_temp.expect_count('collab_invitation_accepted: only that one',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'collab_invitation_accepted'$q$, 1);

-- 3. A wish on a list without accepted member notifies nobody.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000e1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992901, 'Solo', '', 1, 992101, '00000000-0000-4000-e200-0000000000e1');
RESET ROLE;
SELECT pg_temp.expect_count('wish_created on a list without accepted member notifies nobody',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'collab_wishes_added'$q$, 0);

-- Members: A (accepted above), C and D.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.invite_collaborators(992100, ARRAY['00000000-0000-4000-e200-0000000000c1'::uuid, '00000000-0000-4000-e200-0000000000d1'::uuid]);
RESET ROLE;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000c1');
SELECT public.respond_to_invitation(992100, true);
RESET ROLE;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
SELECT public.respond_to_invitation(992100, true);
RESET ROLE;

-- 4. First wish opens a group: B, A and C, not D.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992001, 'Tent', '', 1, 992100, '00000000-0000-4000-e200-0000000000d1');
RESET ROLE;
SELECT pg_temp.expect_count('first wish_created opens a group: B, A and C',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND recipient_id IN ('00000000-0000-4000-e200-0000000000a1', '00000000-0000-4000-e200-0000000000b1', '00000000-0000-4000-e200-0000000000c1')
       AND status = 'pending'
       AND (data ->> 'count')::int = 1
       AND data ->> 'wish_name' = 'Tent'
       AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1'
       AND data ->> 'actor_pseudo' = 'nc_d'
       AND data ->> 'wishlist_id' = '992100'
       AND data ->> 'wishlist_name' = 'Holidays'
       AND send_after = now() + interval '10 minutes'
       AND dedupe_key = '00000000-0000-4000-e200-0000000000d1' || ':992100:' || activity_id::text$q$, 3);
SELECT pg_temp.expect_count('first wish_created: none for the actor',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND recipient_id = '00000000-0000-4000-e200-0000000000d1'$q$, 0);

-- 5. Next wish of the same actor grows the group.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992002, 'Stove', '', 1, 992100, '00000000-0000-4000-e200-0000000000d1');
RESET ROLE;
SELECT pg_temp.expect_count('next wish_created by the same actor grows the group',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending'
       AND (data ->> 'count')::int = 2
       AND data ->> 'wish_name' = 'Stove'
       AND send_after = least(now() + interval '10 minutes', created_at + interval '30 minutes')$q$, 3);
SELECT pg_temp.expect_count('grown group: still one row per recipient',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'collab_wishes_added'$q$, 3);

-- 6. Group capped at 30 minutes after its creation.
UPDATE public.notifications SET created_at = now() - interval '25 minutes'
  WHERE type = 'collab_wishes_added';
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992003, 'Lamp', '', 1, 992100, '00000000-0000-4000-e200-0000000000d1');
RESET ROLE;
SELECT pg_temp.expect_count('group capped at 30 minutes',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND (data ->> 'count')::int = 3
       AND data ->> 'wish_name' = 'Lamp'
       AND send_after = created_at + interval '30 minutes'$q$, 3);

-- 7. Another actor opens another group (and D, now a recipient, gets one).
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000c1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992004, 'Map', '', 1, 992100, '00000000-0000-4000-e200-0000000000c1');
RESET ROLE;
SELECT pg_temp.expect_count('another actor opens another group',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000c1'
       AND (data ->> 'count')::int = 1
       AND recipient_id IN ('00000000-0000-4000-e200-0000000000a1', '00000000-0000-4000-e200-0000000000b1', '00000000-0000-4000-e200-0000000000d1')$q$, 3);
SELECT pg_temp.expect_count('the first actor group is untouched',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1'
       AND (data ->> 'count')::int = 3$q$, 3);

-- 8. A group already claimed is not grown.
UPDATE public.notifications SET status = 'sending'
  WHERE type = 'collab_wishes_added' AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1';
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992005, 'Rope', '', 1, 992100, '00000000-0000-4000-e200-0000000000d1');
RESET ROLE;
SELECT pg_temp.expect_count('a claimed group is not grown',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1'
       AND status = 'sending' AND (data ->> 'count')::int = 3$q$, 3);
SELECT pg_temp.expect_count('a new group opens after a claimed one',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1'
       AND status = 'pending' AND (data ->> 'count')::int = 1
       AND data ->> 'wish_name' = 'Rope'$q$, 3);

ROLLBACK;
