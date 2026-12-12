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
-- Everybody registered a device (a person without one is never queued, see
-- section 11).
INSERT INTO public.device_tokens (token, user_id, platform, locale)
SELECT 'tok-' || right(p.id::text, 4), p.id, 'ios', 'fr'
FROM public.profiles p WHERE p.pseudo LIKE 'nc\_%';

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

-- 9. A wish deleted during the wait leaves the pending groups (the claimed
-- ones are out of reach). D's group of 'Rope' is pending for A, B, C.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992006, 'Axe', '', 1, 992100, '00000000-0000-4000-e200-0000000000d1');
RESET ROLE;
SELECT pg_temp.expect_count('setup: the pending group of D holds Rope and Axe',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending'
       AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1'
       AND (data ->> 'count')::int = 2 AND data ->> 'wish_name' = 'Axe'$q$, 3);
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
DELETE FROM public.wishs WHERE wishlist_id = 992100 AND name = 'Axe';
RESET ROLE;
SELECT pg_temp.expect_count('wish deleted by its author: count 1, name back to Rope',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending'
       AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1'
       AND (data ->> 'count')::int = 1 AND data ->> 'wish_name' = 'Rope'$q$, 3);
-- A wish of an earlier group already being sent: that group follows too (a
-- lost run's row is read again), the pending group of Rope is untouched.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
DELETE FROM public.wishs WHERE wishlist_id = 992100 AND name = 'Tent';
RESET ROLE;
SELECT pg_temp.expect_count('wish of a sending group deleted: the group follows (count 2, Tent gone), the pending one is untouched',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1'
       AND ((status = 'sending' AND (data ->> 'count')::int = 2 AND data ->> 'wish_name' = 'Lamp'
             AND NOT data::text LIKE '%Tent%')
         OR (status = 'pending' AND (data ->> 'count')::int = 1))$q$, 6);
-- The last wish of the group deleted: skipped. Deleted by the owner, not by
-- the author.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
DELETE FROM public.wishs WHERE wishlist_id = 992100 AND name = 'Rope';
RESET ROLE;
SELECT pg_temp.expect_count('last wish of the group deleted (by the owner): group skipped for all',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'skipped' AND (data ->> 'count')::int = 0
       AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1'$q$, 3);
SELECT pg_temp.expect_count('claimed groups still sending',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'sending'$q$, 3);
-- Another wish of D opens a new group (the skipped one is not pending).
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992007, 'Net', '', 1, 992100, '00000000-0000-4000-e200-0000000000d1');
RESET ROLE;
SELECT pg_temp.expect_count('a new group opens after a skipped one',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending'
       AND data ->> 'actor_id' = '00000000-0000-4000-e200-0000000000d1'
       AND (data ->> 'count')::int = 1 AND data ->> 'wish_name' = 'Net'$q$, 3);

-- 10. A member removed or leaving loses their pending groups of the list.
-- Pending now: D's Net group (A, B, C) and C's Map group (A, B, D).
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.remove_collaborator(992100, '00000000-0000-4000-e200-0000000000c1');
RESET ROLE;
SELECT pg_temp.expect_count('member removed: its pending group is skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'skipped'
       AND recipient_id = '00000000-0000-4000-e200-0000000000c1' AND data ->> 'wish_name' = 'Net'$q$, 1);
SELECT pg_temp.expect_count('member removed: the groups of the others stay pending',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending'
       AND recipient_id IN ('00000000-0000-4000-e200-0000000000a1', '00000000-0000-4000-e200-0000000000b1')$q$, 4);
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000a1');
SELECT public.leave_wishlist(992100);
RESET ROLE;
SELECT pg_temp.expect_count('member left: its pending groups are skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'skipped'
       AND recipient_id = '00000000-0000-4000-e200-0000000000a1' AND (data ->> 'count')::int > 0$q$, 2);
SELECT pg_temp.expect_count('member left: the others keep theirs (B: two, D: one)',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending'$q$, 3);
-- A group of another list is not touched.
SELECT pg_temp.expect_count('a claimed group of the leaver is not touched',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'sending'
       AND recipient_id = '00000000-0000-4000-e200-0000000000a1'$q$, 1);

-- A cancelled invitation takes its pending collab_invited with it.
DELETE FROM public.notifications WHERE type = 'collab_invited';
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.invite_collaborators(992100, ARRAY['00000000-0000-4000-e200-0000000000c1'::uuid]);
RESET ROLE;
SELECT pg_temp.expect_count('setup: C has a pending invitation notification',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_invited' AND status = 'pending'
       AND recipient_id = '00000000-0000-4000-e200-0000000000c1'$q$, 1);
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.remove_collaborator(992100, '00000000-0000-4000-e200-0000000000c1');
RESET ROLE;
SELECT pg_temp.expect_count('invitation cancelled: collab_invited skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_invited' AND status = 'skipped'
       AND recipient_id = '00000000-0000-4000-e200-0000000000c1'$q$, 1);

-- 11. No device token, no row: E (no token) is invited, and a group of wishes
-- is not opened for a member without token.
DELETE FROM public.device_tokens WHERE user_id = '00000000-0000-4000-e200-0000000000d1';
DELETE FROM public.notifications;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992008, 'Pan', '', 1, 992100, '00000000-0000-4000-e200-0000000000b1');
RESET ROLE;
SELECT pg_temp.expect_count('wishes added: the member without token (D) gets no group',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND recipient_id = '00000000-0000-4000-e200-0000000000d1'$q$, 0);
-- D registers a device again: the next addition opens a group for D.
INSERT INTO public.device_tokens (token, user_id, platform, locale)
VALUES ('tok-nc-d', '00000000-0000-4000-e200-0000000000d1', 'ios', 'fr');
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992009, 'Lid', '', 1, 992100, '00000000-0000-4000-e200-0000000000b1');
RESET ROLE;
SELECT pg_temp.expect_count('wishes added: the member with a token (D) gets a group',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND recipient_id = '00000000-0000-4000-e200-0000000000d1'
       AND data ->> 'wish_name' = 'Lid'$q$, 1);

-- 12. A wish that left the list leaves its pending groups, with no user behind
-- the statement (no activity logged) or when moved to another list of the owner.
DELETE FROM public.notifications;
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (992102, 'Other', '00000000-0000-4000-e200-0000000000b1', '#FFFFFF', '00000000-0000-4000-e200-0000000000b1', 'public');
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992010, 'Mug', '', 1, 992100, '00000000-0000-4000-e200-0000000000b1');
RESET ROLE;
SELECT pg_temp.expect_count('setup: D has a pending group with Mug',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending' AND data ->> 'wish_name' = 'Mug'$q$, 1);
-- The app cannot move a wish out of a collaborative list (check_wish_move):
-- a service job or a migration can.
UPDATE public.wishs SET wishlist_id = 992102 WHERE wishlist_id = 992100 AND name = 'Mug';
SELECT pg_temp.expect_count('wish moved to another list: its group is skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'skipped' AND (data ->> 'count')::int = 0$q$, 1);
DELETE FROM public.notifications;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992011, 'Jar', '', 1, 992100, '00000000-0000-4000-e200-0000000000b1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992012, 'Pot', '', 1, 992100, '00000000-0000-4000-e200-0000000000b1');
RESET ROLE;
-- No auth.uid(): nothing in wishlist_activities for this deletion.
DELETE FROM public.wishs WHERE wishlist_id = 992100 AND name = 'Pot';
SELECT pg_temp.expect_count('wish deleted without a user: count goes down, name back to Jar',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending'
       AND (data ->> 'count')::int = 1 AND data ->> 'wish_name' = 'Jar'$q$, 1);

-- 13. Cancelled then invited again the same day: the new invitation is sent.
DELETE FROM public.notifications;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.invite_collaborators(992100, ARRAY['00000000-0000-4000-e200-0000000000c1'::uuid]);
RESET ROLE;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.remove_collaborator(992100, '00000000-0000-4000-e200-0000000000c1');
RESET ROLE;
SELECT pg_temp.expect_count('setup: the first invitation is skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_invited' AND status = 'skipped'
       AND recipient_id = '00000000-0000-4000-e200-0000000000c1'$q$, 1);
-- A device already rung stays rung: delivered_tokens survives the revival.
UPDATE public.notifications SET delivered_tokens = ARRAY[public.token_hash('tok-nc-c')] WHERE type = 'collab_invited';
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.invite_collaborators(992100, ARRAY['00000000-0000-4000-e200-0000000000c1'::uuid]);
RESET ROLE;
SELECT pg_temp.expect_count('invited again the same day: the row is pending again, once',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_invited' AND status = 'pending' AND attempts = 0
       AND recipient_id = '00000000-0000-4000-e200-0000000000c1'$q$, 1);
SELECT pg_temp.expect_count('invited again: still a single row',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'collab_invited'$q$, 1);
SELECT pg_temp.expect_value('invited again: pending, delivered_tokens kept, new activity',
  $q$SELECT status::text || ' ' || delivered_tokens::text || ' ' || (activity_id IS NOT NULL)::text
     FROM public.notifications WHERE type = 'collab_invited'$q$,
  'pending {' || public.token_hash('tok-nc-c') || '} true');

-- 13b. A renamed wish is renamed in the groups; failed and sending groups
-- follow the deletions too. D is a member of 992100 and has a device.
DELETE FROM public.notifications;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992020, 'Lmap', '', 1, 992100, '00000000-0000-4000-e200-0000000000b1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992021, 'Cord', '', 1, 992100, '00000000-0000-4000-e200-0000000000b1');
UPDATE public.wishs SET name = 'Lampe', updated_by = '00000000-0000-4000-e200-0000000000b1'
WHERE wishlist_id = 992100 AND name = 'Lmap';
RESET ROLE;
SELECT pg_temp.expect_count('wish renamed: its name changes in the group, wish_name stays the last wish',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending' AND (data ->> 'count')::int = 2
       AND data ->> 'wish_name' = 'Cord'
       AND data -> 'wishes' -> 0 ->> 'name' = 'Lampe' AND NOT data::text LIKE '%Lmap%'$q$, 1);
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
UPDATE public.wishs SET name = 'Corde', updated_by = '00000000-0000-4000-e200-0000000000b1'
WHERE wishlist_id = 992100 AND name = 'Cord';
RESET ROLE;
SELECT pg_temp.expect_count('last wish renamed: wish_name follows',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND data ->> 'wish_name' = 'Corde'$q$, 1);
UPDATE public.notifications SET status = 'failed', attempts = 1 WHERE type = 'collab_wishes_added';
DELETE FROM public.wishs WHERE wishlist_id = 992100 AND name = 'Corde';
SELECT pg_temp.expect_count('failed group: a deleted wish leaves it (count 1, name Lampe), status kept',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'failed' AND (data ->> 'count')::int = 1
       AND data ->> 'wish_name' = 'Lampe'$q$, 1);
DELETE FROM public.wishs WHERE wishlist_id = 992100 AND name = 'Lampe';
SELECT pg_temp.expect_count('failed group: the last wish deleted, the group is skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'skipped' AND (data ->> 'count')::int = 0$q$, 1);
-- A leaving member loses the failed group too (D's group, B adds, D leaves).
DELETE FROM public.notifications;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
  VALUES (992022, 'Hat', '', 1, 992100, '00000000-0000-4000-e200-0000000000b1');
RESET ROLE;
UPDATE public.notifications SET status = 'failed', attempts = 1 WHERE type = 'collab_wishes_added';
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
SELECT public.leave_wishlist(992100);
RESET ROLE;
SELECT pg_temp.expect_count('member left: the failed group is skipped too',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'skipped' AND recipient_id = '00000000-0000-4000-e200-0000000000d1'$q$, 1);
-- D joins again for the next sections.
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
SELECT public.invite_collaborators(992100, ARRAY['00000000-0000-4000-e200-0000000000d1'::uuid]);
RESET ROLE;
SELECT pg_temp.act_as('00000000-0000-4000-e200-0000000000d1');
SELECT public.respond_to_invitation(992100, true);
RESET ROLE;

-- 14. Deleting a wishlist or an account while a pending group holds two wishes
-- (the cascade deletes the activities in the same statement).
CREATE FUNCTION pg_temp.shared_list_with_group(p_list bigint, p_member uuid)
RETURNS void LANGUAGE plpgsql AS $f$
BEGIN
  INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
    (p_list, 'Cascade', '00000000-0000-4000-e200-0000000000b1', '#FFFFFF', '00000000-0000-4000-e200-0000000000b1', 'public');
  PERFORM pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
  PERFORM public.invite_collaborators(p_list, ARRAY[p_member]);
  PERFORM set_config('role', 'postgres', true);
  PERFORM pg_temp.act_as(p_member);
  PERFORM public.respond_to_invitation(p_list, true);
  PERFORM pg_temp.act_as('00000000-0000-4000-e200-0000000000b1');
  INSERT INTO public.wishs (name, description, quantity, wishlist_id, updated_by)
  VALUES ('W1', '', 1, p_list, '00000000-0000-4000-e200-0000000000b1'),
         ('W2', '', 1, p_list, '00000000-0000-4000-e200-0000000000b1');
  PERFORM set_config('role', 'postgres', true);
END $f$;

DELETE FROM public.notifications;
SELECT pg_temp.shared_list_with_group(992103, '00000000-0000-4000-e200-0000000000d1');
SELECT pg_temp.expect_count('setup: a pending group of two wishes for D',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending' AND (data ->> 'count')::int = 2
       AND data ->> 'wishlist_id' = '992103'$q$, 1);
DELETE FROM public.wishlists WHERE id = 992103;
SELECT pg_temp.expect_count('wishlist deleted with a two-wish group pending: no error, activity link cleared',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND data ->> 'wishlist_id' = '992103' AND activity_id IS NULL$q$, 1);

SELECT pg_temp.shared_list_with_group(992104, '00000000-0000-4000-e200-0000000000d1');
DELETE FROM auth.users WHERE id = '00000000-0000-4000-e200-0000000000d1';
SELECT pg_temp.expect_count('member account deleted with a two-wish group pending for them: no error',
  $q$SELECT count(*) FROM public.notifications WHERE recipient_id = '00000000-0000-4000-e200-0000000000d1'$q$, 0);

-- A list deleted, its owner's account deleted later: the group row of C stays
-- after the list (its activity link cleared) and goes with the owner, found on
-- owner_id alone.
SELECT pg_temp.shared_list_with_group(992106, '00000000-0000-4000-e200-0000000000c1');
DELETE FROM public.wishlists WHERE id = 992106;
SELECT pg_temp.expect_count('list deleted: the group row of C stays',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e200-0000000000c1'
       AND type = 'collab_wishes_added' AND data ->> 'wishlist_id' = '992106'$q$, 1);

SELECT pg_temp.shared_list_with_group(992105, '00000000-0000-4000-e200-0000000000c1');
SELECT pg_temp.expect_count('setup: a pending group of two wishes for C',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'collab_wishes_added' AND status = 'pending' AND (data ->> 'count')::int = 2
       AND data ->> 'wishlist_id' = '992105'$q$, 1);
DELETE FROM auth.users WHERE id = '00000000-0000-4000-e200-0000000000b1';
SELECT pg_temp.expect_count('owner account deleted with a two-wish group pending: no error',
  $q$SELECT count(*) FROM public.wishlists WHERE id_owner = '00000000-0000-4000-e200-0000000000b1'$q$, 0);
SELECT pg_temp.expect_count('owner account deleted: the row about an already deleted list is gone too',
  $q$SELECT count(*) FROM public.notifications WHERE data ->> 'wishlist_id' = '992106'$q$, 0);
SELECT pg_temp.expect_count('owner account deleted: the groups and invitations that carry its pseudo are gone',
  $q$SELECT count(*) FROM public.notifications WHERE data::text LIKE '%nc_b%' OR data::text LIKE '%Cascade%'$q$, 0);

ROLLBACK;
