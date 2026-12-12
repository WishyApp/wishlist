-- Rules of the notifications outbox, friends and bookings
-- (20261208100001_notifications).
--
-- Triggers on friendships, wishlist_activities and booked_wish_removals queue
-- one row per recipient. A booking never queues anything for the owner or the
-- members of the wishlist. Clients have no access to the table. The purge
-- deletes every row older than 90 days, whatever its status.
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

-- Fixtures. A and B are friends-to-be. B owns a public wishlist shared with E
-- (collaborator); C and D book wishes of B. C is also a collaborator.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-e100-0000000000a1'),
  ('00000000-0000-4000-e100-0000000000b1'),
  ('00000000-0000-4000-e100-0000000000c1'),
  ('00000000-0000-4000-e100-0000000000d1'),
  ('00000000-0000-4000-e100-0000000000e1'),
  ('00000000-0000-4000-e100-0000000000f1');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e100-0000000000a1', 'nt_a'),
  ('00000000-0000-4000-e100-0000000000b1', 'nt_b'),
  ('00000000-0000-4000-e100-0000000000c1', 'nt_c'),
  ('00000000-0000-4000-e100-0000000000d1', 'nt_d'),
  ('00000000-0000-4000-e100-0000000000e1', 'nt_e'),
  ('00000000-0000-4000-e100-0000000000f1', 'nt_f');
-- Everyone but F (no token, see section 10) registered a device: a person
-- without device token is never queued.
INSERT INTO public.device_tokens (token, user_id, platform, locale)
SELECT 'tok-' || right(p.id::text, 4), p.id, 'ios', 'fr'
FROM public.profiles p
WHERE p.id IN ('00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000b1',
               '00000000-0000-4000-e100-0000000000c1', '00000000-0000-4000-e100-0000000000d1',
               '00000000-0000-4000-e100-0000000000e1');

-- 1. friend_request on pending insert.
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990001, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000b1', 'pending');
SELECT pg_temp.expect_count('friend_request on pending insert: one row for B',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000b1' AND type = 'friend_request'
       AND data ->> 'actor_pseudo' = 'nt_a'
       AND data ->> 'actor_id' = '00000000-0000-4000-e100-0000000000a1'
       AND dedupe_key = '00000000-0000-4000-e100-0000000000a1:' || public.paris_today()::text
       AND status = 'pending'$q$, 1);
SELECT pg_temp.expect_count('friend_request: nothing for A',
  $q$SELECT count(*) FROM public.notifications WHERE recipient_id = '00000000-0000-4000-e100-0000000000a1'$q$, 0);

-- 2. Not repeated the same day.
DELETE FROM public.friendships WHERE id = 990001;
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990002, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000b1', 'pending');
SELECT pg_temp.expect_count('friend_request not repeated the same day',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000b1' AND type = 'friend_request'$q$, 1);

-- 3. friend_accepted on pending -> accepted; rejected creates nothing.
UPDATE public.friendships SET status = 'accepted' WHERE id = 990002;
SELECT pg_temp.expect_count('friend_accepted: one row for the requester A, keyed by the friendship',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000a1' AND type = 'friend_accepted'
       AND dedupe_key = '990002'
       AND data ->> 'actor_pseudo' = 'nt_b'
       AND data ->> 'actor_id' = '00000000-0000-4000-e100-0000000000b1'$q$, 1);
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990003, '00000000-0000-4000-e100-0000000000d1', '00000000-0000-4000-e100-0000000000e1', 'pending');
UPDATE public.friendships SET status = 'rejected' WHERE id = 990003;
SELECT pg_temp.expect_count('friend_accepted: a rejection creates nothing',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000d1'$q$, 0);
-- Friends for the collaboration below (accepted on insert: no notification).
INSERT INTO public.friendships (requester_id, receiver_id, status) VALUES
  ('00000000-0000-4000-e100-0000000000b1', '00000000-0000-4000-e100-0000000000c1', 'accepted'),
  ('00000000-0000-4000-e100-0000000000b1', '00000000-0000-4000-e100-0000000000e1', 'accepted'),
  ('00000000-0000-4000-e100-0000000000b1', '00000000-0000-4000-e100-0000000000d1', 'accepted');
SELECT pg_temp.expect_count('an accepted insert creates nothing',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000c1'
        OR (recipient_id = '00000000-0000-4000-e100-0000000000e1' AND type <> 'friend_request')$q$, 0);

-- 4. booked_wish_updated.
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (990100, 'Birthday', '00000000-0000-4000-e100-0000000000b1', '#FFFFFF', '00000000-0000-4000-e100-0000000000b1', 'public');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (991001, 'Lamp', '', 2, 990100, '00000000-0000-4000-e100-0000000000b1'),
  (991002, 'Vase', '', 2, 990100, '00000000-0000-4000-e100-0000000000b1');
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000b1');
SELECT public.invite_collaborators(990100, ARRAY['00000000-0000-4000-e100-0000000000e1'::uuid]);
RESET ROLE;
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000e1');
SELECT public.respond_to_invitation(990100, true);
RESET ROLE;

-- C (not a member yet) and D book the lamp and the vase; E is a member and
-- books nothing.
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000c1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (991001, '00000000-0000-4000-e100-0000000000c1', 1),
  (991002, '00000000-0000-4000-e100-0000000000c1', 1);
RESET ROLE;
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000d1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (991001, '00000000-0000-4000-e100-0000000000d1', 1),
  (991002, '00000000-0000-4000-e100-0000000000d1', 1);
RESET ROLE;

-- 7 (here, before any edit). A booking never notifies the owner nor the members.
SELECT pg_temp.expect_count('a booking never notifies the owner nor members',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id IN ('00000000-0000-4000-e100-0000000000b1', '00000000-0000-4000-e100-0000000000e1')
       AND type NOT IN ('friend_request', 'friend_accepted', 'collab_invited', 'collab_invitation_accepted')$q$, 0);
SELECT pg_temp.expect_count('a booking notifies nobody',
  $q$SELECT count(*) FROM public.notifications WHERE type NOT IN ('friend_request', 'friend_accepted', 'collab_invited', 'collab_invitation_accepted')$q$, 0);

-- C then joins the wishlist as a collaborator (a member cannot book, so the
-- booking comes first).
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000b1');
SELECT public.invite_collaborators(990100, ARRAY['00000000-0000-4000-e100-0000000000c1'::uuid]);
RESET ROLE;
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000c1');
SELECT public.respond_to_invitation(990100, true);
RESET ROLE;

-- Non-content field: nothing.
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000b1');
UPDATE public.wishs SET is_favourite = true, updated_by = '00000000-0000-4000-e100-0000000000b1' WHERE id = 991001;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_updated ignores non-content fields',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'booked_wish_updated'$q$, 0);

-- Content field: one row for C and one for D.
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000b1');
UPDATE public.wishs SET price = 25, updated_by = '00000000-0000-4000-e100-0000000000b1' WHERE id = 991001;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_updated for the bookers: C and D',
  $q$SELECT count(*) FROM public.notifications n
     WHERE n.type = 'booked_wish_updated'
       AND n.recipient_id IN ('00000000-0000-4000-e100-0000000000c1', '00000000-0000-4000-e100-0000000000d1')
       AND n.activity_id IS NOT NULL
       AND n.dedupe_key = n.activity_id::text
       AND n.data = jsonb_build_object('actor_id', '00000000-0000-4000-e100-0000000000b1',
                                       'owner_id', '00000000-0000-4000-e100-0000000000b1',
                                       'actor_pseudo', 'nt_b', 'wish_id', 991001,
                                       'wishlist_id', 990100, 'wish_name', 'Lamp')$q$, 2);
SELECT pg_temp.expect_count('booked_wish_updated: exactly two rows',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'booked_wish_updated'$q$, 2);

-- A collaborator who booked and edits the wish is not notified of their own edit.
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000c1');
UPDATE public.wishs SET name = 'Red lamp', updated_by = '00000000-0000-4000-e100-0000000000c1' WHERE id = 991001;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_updated: nothing for the actor C',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND recipient_id = '00000000-0000-4000-e100-0000000000c1'$q$, 1);
SELECT pg_temp.expect_count('booked_wish_updated: D notified of the edit by C, with the new name',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND recipient_id = '00000000-0000-4000-e100-0000000000d1'
       AND data ->> 'actor_pseudo' = 'nt_c' AND data ->> 'wish_name' = 'Red lamp'$q$, 1);

-- Received: once the owner has received all that was booked, an edit tells the
-- bookers nothing (Vase: booked 1 by C and 1 by D, received 2).
INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity)
VALUES ('00000000-0000-4000-e100-0000000000b1', 991002, 990100, 2);
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000b1');
UPDATE public.wishs SET description = 'Blue', updated_by = '00000000-0000-4000-e100-0000000000b1' WHERE id = 991002;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_updated: nothing once the wish is received',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002'$q$, 0);
-- Partly received (1 of 2): the bookers are still told.
UPDATE public.user_completed_wishs SET quantity = 1 WHERE wish_id = 991002;
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000b1');
UPDATE public.wishs SET description = 'Green', updated_by = '00000000-0000-4000-e100-0000000000b1' WHERE id = 991002;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_updated: still told when only partly received',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002'$q$, 2);
DELETE FROM public.user_completed_wishs WHERE wish_id = 991002;
DELETE FROM public.notifications WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002';

-- A booker whose receipt request was answered "received" is not told (Vase:
-- C confirmed, D not), the other booker still is.
INSERT INTO public.receipt_requests
  (booker_id, wish_id, owner_id, booker_pseudo, owner_pseudo, answer, answered_at)
VALUES ('00000000-0000-4000-e100-0000000000c1', 991002, '00000000-0000-4000-e100-0000000000b1',
        'nt_c', 'nt_b', 'received', now());
DELETE FROM public.user_completed_wishs WHERE wish_id = 991002;
DELETE FROM public.notifications WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002';
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000b1');
UPDATE public.wishs SET description = 'Pink', updated_by = '00000000-0000-4000-e100-0000000000b1' WHERE id = 991002;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_updated: C (confirmed received) not told, D told',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002'
       AND recipient_id = '00000000-0000-4000-e100-0000000000d1'$q$, 1);
SELECT pg_temp.expect_count('booked_wish_updated: nothing for C',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002'
       AND recipient_id = '00000000-0000-4000-e100-0000000000c1'$q$, 0);
DELETE FROM public.receipt_requests WHERE wish_id = 991002;
DELETE FROM public.notifications WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002';

-- The owner's own booking on their wish is not notified (a booking by the
-- owner is possible on the data side, record_booked_wish_removals excludes it).
UPDATE public.wishs SET quantity = 5 WHERE id = 991002;
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity)
VALUES (991002, '00000000-0000-4000-e100-0000000000b1', 1);
DELETE FROM public.notifications WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002';
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000c1');
UPDATE public.wishs SET price = 9, updated_by = '00000000-0000-4000-e100-0000000000c1' WHERE id = 991002;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_updated: nothing for the owner who booked their own wish',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated'
       AND recipient_id = '00000000-0000-4000-e100-0000000000b1'$q$, 0);
SELECT pg_temp.expect_count('booked_wish_updated: D still told of that edit (C is the actor)',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002'$q$, 1);
DELETE FROM public.wish_taken_by_user
WHERE wish_id = 991002 AND user_id = '00000000-0000-4000-e100-0000000000b1';
DELETE FROM public.notifications WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002';

-- A move is not an edit: an activity whose fields carry wishlist_id (what
-- restore_completed_wish writes) notifies nobody, quantity or not.
INSERT INTO public.wishlist_activities (wishlist_id, actor_id, action, wish_id, metadata)
VALUES (990100, '00000000-0000-4000-e100-0000000000b1', 'wish_updated', 991002,
        '{"wish_name": "Vase", "fields": ["quantity", "wishlist_id"]}');
SELECT pg_temp.expect_count('booked_wish_updated: nothing when the fields carry wishlist_id',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002'$q$, 0);
INSERT INTO public.wishlist_activities (wishlist_id, actor_id, action, wish_id, metadata)
VALUES (990100, '00000000-0000-4000-e100-0000000000b1', 'wish_updated', 991002,
        '{"wish_name": "Vase", "fields": ["quantity"]}');
SELECT pg_temp.expect_count('booked_wish_updated: the same edit without the move notifies',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002'$q$, 2);
DELETE FROM public.notifications WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002';

-- A closed list does not filter (decision of the owner of the app).
UPDATE public.wishlists SET is_closed = true WHERE id = 990100;
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000b1');
UPDATE public.wishs SET description = 'Closed', updated_by = '00000000-0000-4000-e100-0000000000b1' WHERE id = 991002;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_updated: told even when the list is closed',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002'$q$, 2);
UPDATE public.wishlists SET is_closed = false WHERE id = 990100;
DELETE FROM public.notifications WHERE type = 'booked_wish_updated' AND data ->> 'wish_id' = '991002';

-- 5. booked_wish_removed from booked_wish_removals insert (owner deletes the wish).
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000b1');
DELETE FROM public.wishs WHERE id = 991001;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_removed: one row per booker, keyed by the removal',
  $q$SELECT count(*) FROM public.notifications n
     JOIN public.booked_wish_removals r ON r.id::text = n.dedupe_key AND r.booker_id = n.recipient_id
     WHERE n.type = 'booked_wish_removed'
       AND n.data = jsonb_build_object('owner_id', '00000000-0000-4000-e100-0000000000b1',
                                       'owner_pseudo', 'nt_b', 'wish_name', 'Red lamp', 'wishlist_name', 'Birthday')$q$, 2);
SELECT pg_temp.expect_count('booked_wish_removed: nothing for the owner nor E',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_removed'
       AND recipient_id IN ('00000000-0000-4000-e100-0000000000b1', '00000000-0000-4000-e100-0000000000e1')$q$, 0);

-- A collaborator who booked a wish and removes it is not told of their own
-- removal; the other booker is.
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000c1');
DELETE FROM public.wishs WHERE id = 991002;
RESET ROLE;
SELECT pg_temp.expect_count('booked_wish_removed: the removal by C is recorded for C and D',
  $q$SELECT count(*) FROM public.booked_wish_removals
     WHERE wish_id = 991002
       AND booker_id IN ('00000000-0000-4000-e100-0000000000c1', '00000000-0000-4000-e100-0000000000d1')$q$, 2);
SELECT pg_temp.expect_count('booked_wish_removed: nothing for C, who removed the wish',
  $q$SELECT count(*) FROM public.notifications n
     JOIN public.booked_wish_removals r ON r.id::text = n.dedupe_key
     WHERE n.type = 'booked_wish_removed' AND r.wish_id = 991002
       AND n.recipient_id = '00000000-0000-4000-e100-0000000000c1'$q$, 0);
SELECT pg_temp.expect_count('booked_wish_removed: D is told of the removal by C',
  $q$SELECT count(*) FROM public.notifications n
     JOIN public.booked_wish_removals r ON r.id::text = n.dedupe_key
     WHERE n.type = 'booked_wish_removed' AND r.wish_id = 991002
       AND n.recipient_id = '00000000-0000-4000-e100-0000000000d1'
       AND n.data ->> 'wish_name' = 'Vase'$q$, 1);

-- 6. No client access.
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000c1');
SELECT pg_temp.expect_denied('authenticated cannot SELECT notifications',
  $q$SELECT count(*) FROM public.notifications$q$);
SELECT pg_temp.expect_denied('authenticated cannot INSERT into notifications',
  $q$INSERT INTO public.notifications (recipient_id, type, data, dedupe_key)
     VALUES ('00000000-0000-4000-e100-0000000000c1', 'friend_request', '{}', 'x')$q$);
SELECT pg_temp.expect_denied('authenticated cannot UPDATE notifications',
  $q$UPDATE public.notifications SET status = 'sent'$q$);
SELECT pg_temp.expect_denied('authenticated cannot DELETE from notifications',
  $q$DELETE FROM public.notifications$q$);
SELECT pg_temp.expect_denied('authenticated cannot call enqueue_notification',
  $q$SELECT public.enqueue_notification('00000000-0000-4000-e100-0000000000c1', 'friend_request', 'x', '{}')$q$);
SELECT pg_temp.expect_denied('authenticated cannot call purge_old_notifications',
  $q$SELECT public.purge_old_notifications()$q$);
RESET ROLE;
SELECT pg_temp.act_as_anon();
SELECT pg_temp.expect_denied('anon cannot SELECT notifications',
  $q$SELECT count(*) FROM public.notifications$q$);
RESET ROLE;

-- enqueue_notification: NULL recipient is a no-op, a repeat is ignored.
SELECT public.enqueue_notification(NULL, 'friend_request', 'k', '{}');
SELECT public.enqueue_notification('00000000-0000-4000-e100-0000000000e1', 'christmas_reminder', 'k', '{}');
SELECT public.enqueue_notification('00000000-0000-4000-e100-0000000000e1', 'christmas_reminder', 'k', '{"again": true}');
SELECT pg_temp.expect_count('enqueue_notification: NULL ignored, duplicate ignored',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'christmas_reminder' AND dedupe_key = 'k' AND data = '{}'::jsonb$q$, 1);

-- 7b. A person without device token is never queued, whatever the producer.
SELECT public.enqueue_notification('00000000-0000-4000-e100-0000000000f1', 'christmas_reminder', 'nt', '{}');
INSERT INTO public.friendships (requester_id, receiver_id, status) VALUES
  ('00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000f1', 'pending');
SELECT pg_temp.expect_count('no token, no row: enqueue_notification and friend_request skip F',
  $q$SELECT count(*) FROM public.notifications WHERE recipient_id = '00000000-0000-4000-e100-0000000000f1'$q$, 0);
-- F registers a device: the next event is queued.
INSERT INTO public.device_tokens (token, user_id, platform, locale)
VALUES ('tok-f', '00000000-0000-4000-e100-0000000000f1', 'android', 'fr');
SELECT public.enqueue_notification('00000000-0000-4000-e100-0000000000f1', 'christmas_reminder', 'nt', '{}');
SELECT pg_temp.expect_count('with a token the row is queued',
  $q$SELECT count(*) FROM public.notifications WHERE recipient_id = '00000000-0000-4000-e100-0000000000f1'$q$, 1);
DELETE FROM public.notifications WHERE recipient_id = '00000000-0000-4000-e100-0000000000f1';

-- 7c. A cancelled request, or a friend removed, takes its pending notification
-- (pending or failed; a row being sent is out of reach).
DELETE FROM public.friendships
WHERE requester_id = '00000000-0000-4000-e100-0000000000a1' AND receiver_id = '00000000-0000-4000-e100-0000000000f1';
DELETE FROM public.notifications WHERE recipient_id = '00000000-0000-4000-e100-0000000000f1';
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990010, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000f1', 'pending');
SELECT pg_temp.expect_count('setup: F has a pending friend_request',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000f1' AND type = 'friend_request' AND status = 'pending'$q$, 1);
UPDATE public.notifications SET status = 'failed' WHERE recipient_id = '00000000-0000-4000-e100-0000000000f1';
DELETE FROM public.friendships WHERE id = 990010;
SELECT pg_temp.expect_count('friendship deleted: the failed friend_request is skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000f1' AND type = 'friend_request' AND status = 'skipped'$q$, 1);
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990011, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000f1', 'pending');
UPDATE public.notifications SET status = 'sending'
WHERE recipient_id = '00000000-0000-4000-e100-0000000000f1' AND dedupe_key LIKE '%:%' AND status = 'pending';
DELETE FROM public.friendships WHERE id = 990011;
SELECT pg_temp.expect_count('friendship deleted: a row already being sent is left alone',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000f1' AND status = 'sending'$q$, 1);
-- friend_accepted: A asked F, F accepted, then unfriends before A is told.
DELETE FROM public.notifications WHERE recipient_id IN
  ('00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000f1');
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990012, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000f1', 'pending');
UPDATE public.friendships SET status = 'accepted' WHERE id = 990012;
SELECT pg_temp.expect_count('setup: A has a pending friend_accepted',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000a1' AND type = 'friend_accepted' AND status = 'pending'$q$, 1);
DELETE FROM public.friendships WHERE id = 990012;
SELECT pg_temp.expect_count('friend removed: the pending friend_accepted is skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000a1' AND type = 'friend_accepted' AND status = 'skipped'$q$, 1);
DELETE FROM public.device_tokens WHERE token = 'tok-f';
DELETE FROM public.notifications WHERE recipient_id IN
  ('00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000f1');

-- 7d. Account deleted: what the other people hold about it goes. G owns a
-- list with a wish booked by H, is friend of H and I. H and I have a device.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-e100-0000000000a7'), ('00000000-0000-4000-e100-0000000000a8'), ('00000000-0000-4000-e100-0000000000a9');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e100-0000000000a7', 'nt_g'), ('00000000-0000-4000-e100-0000000000a8', 'nt_h'), ('00000000-0000-4000-e100-0000000000a9', 'nt_i');
INSERT INTO public.device_tokens (token, user_id, platform, locale) VALUES
  ('tok-h', '00000000-0000-4000-e100-0000000000a8', 'ios', 'fr'), ('tok-i', '00000000-0000-4000-e100-0000000000a9', 'ios', 'fr');
INSERT INTO public.friendships (requester_id, receiver_id, status) VALUES
  ('00000000-0000-4000-e100-0000000000a7', '00000000-0000-4000-e100-0000000000a8', 'accepted'),
  ('00000000-0000-4000-e100-0000000000a7', '00000000-0000-4000-e100-0000000000a9', 'accepted');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (990150, 'G list', '00000000-0000-4000-e100-0000000000a7', '#FFFFFF', '00000000-0000-4000-e100-0000000000a7', 'public');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (991501, 'G gift', '', 2, 990150, '00000000-0000-4000-e100-0000000000a7');
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000a8');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES (991501, '00000000-0000-4000-e100-0000000000a8', 1);
RESET ROLE;
-- G edits the wish (booked_wish_updated for H), a friend request from G to I
-- (made by hand: the pair is already friends), a birthday copy for I, then
-- deletes the wish (booked_wish_removed for H).
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000a7');
UPDATE public.wishs SET price = 5, updated_by = '00000000-0000-4000-e100-0000000000a7' WHERE id = 991501;
RESET ROLE;
SELECT public.enqueue_notification('00000000-0000-4000-e100-0000000000a9', 'friend_request', '00000000-0000-4000-e100-0000000000a7:x',
  '{"actor_id": "00000000-0000-4000-e100-0000000000a7", "actor_pseudo": "nt_g"}');
SELECT public.enqueue_notification('00000000-0000-4000-e100-0000000000a9', 'friend_birthday', '00000000-0000-4000-e100-0000000000a7:2026',
  '{"friend_id": "00000000-0000-4000-e100-0000000000a7", "friend_pseudo": "nt_g", "birthday": "2026-12-20"}');
SELECT pg_temp.act_as('00000000-0000-4000-e100-0000000000a7');
DELETE FROM public.wishs WHERE id = 991501;
RESET ROLE;
-- A row about somebody else stays.
SELECT public.enqueue_notification('00000000-0000-4000-e100-0000000000a9', 'friend_request', 'keep',
  '{"actor_id": "00000000-0000-4000-e100-0000000000a8", "actor_pseudo": "nt_h"}');
SELECT pg_temp.expect_count('setup: H and I hold 3 rows about G (updated, removed, request) + birthday',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id IN ('00000000-0000-4000-e100-0000000000a8', '00000000-0000-4000-e100-0000000000a9')
       AND dedupe_key <> 'keep'$q$, 4);
DELETE FROM auth.users WHERE id = '00000000-0000-4000-e100-0000000000a7';
SELECT pg_temp.expect_count('account deleted: nothing about it stays in the rows of H and I',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id IN ('00000000-0000-4000-e100-0000000000a8', '00000000-0000-4000-e100-0000000000a9')
       AND dedupe_key <> 'keep'$q$, 0);
SELECT pg_temp.expect_count('account deleted: a row about another person stays',
  $q$SELECT count(*) FROM public.notifications WHERE dedupe_key = 'keep'$q$, 1);
SELECT pg_temp.expect_count('account deleted: no pseudo of G left anywhere in the log',
  $q$SELECT count(*) FROM public.notifications WHERE data::text LIKE '%nt_g%' OR data::text LIKE '%G gift%' OR data::text LIKE '%G list%'$q$, 0);

-- 7e. A birthday removed or changed: the copies in the friends' rows go.
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-e100-0000000000aa');
INSERT INTO public.profiles (id, pseudo) VALUES ('00000000-0000-4000-e100-0000000000aa', 'nt_j');
INSERT INTO public.profile_birthdays (profile_id, month, day) VALUES ('00000000-0000-4000-e100-0000000000aa', 12, 20);
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, status) VALUES
  ('00000000-0000-4000-e100-0000000000a9', 'friend_birthday', '00000000-0000-4000-e100-0000000000aa:2026',
   '{"friend_id": "00000000-0000-4000-e100-0000000000aa", "birthday": "2026-12-20"}', 'sent');
UPDATE public.profile_birthdays SET day = 21 WHERE profile_id = '00000000-0000-4000-e100-0000000000aa';
SELECT pg_temp.expect_count('birthday changed: a sent copy is emptied (friend_id only), its key kept',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'friend_birthday' AND status = 'sent'
       AND dedupe_key = '00000000-0000-4000-e100-0000000000aa:2026'
       AND data = '{"friend_id": "00000000-0000-4000-e100-0000000000aa"}'$q$, 1);
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, status) VALUES
  ('00000000-0000-4000-e100-0000000000a9', 'friend_birthday', '00000000-0000-4000-e100-0000000000aa:2027',
   '{"friend_id": "00000000-0000-4000-e100-0000000000aa", "birthday": "2027-12-21"}', 'failed');
UPDATE public.profile_birthdays SET day = 21 WHERE profile_id = '00000000-0000-4000-e100-0000000000aa';
SELECT pg_temp.expect_count('birthday rewritten with the same value: both copies stay',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'friend_birthday'$q$, 2);
DELETE FROM public.profile_birthdays WHERE profile_id = '00000000-0000-4000-e100-0000000000aa';
SELECT pg_temp.expect_count('birthday removed: the unsent copy is deleted, the sent one stays emptied',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'friend_birthday' AND status = 'sent' AND data ? 'friend_id' AND NOT data ? 'birthday'$q$, 1);
SELECT pg_temp.expect_count('birthday removed: only the emptied one is left',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'friend_birthday'$q$, 1);
DELETE FROM public.notifications WHERE dedupe_key = 'keep';

-- 7e2. A birthday changed while a copy is being sent: emptied, kept.
INSERT INTO public.profile_birthdays (profile_id, month, day) VALUES ('00000000-0000-4000-e100-0000000000aa', 12, 20);
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, status) VALUES
  ('00000000-0000-4000-e100-0000000000a9', 'friend_birthday', '00000000-0000-4000-e100-0000000000aa:2029',
   '{"friend_id": "00000000-0000-4000-e100-0000000000aa", "birthday": "2029-12-20"}', 'sending'),
  ('00000000-0000-4000-e100-0000000000a9', 'friend_birthday', '00000000-0000-4000-e100-0000000000aa:2030',
   '{"friend_id": "00000000-0000-4000-e100-0000000000aa", "birthday": "2030-12-20"}', 'skipped');
UPDATE public.profile_birthdays SET day = 22 WHERE profile_id = '00000000-0000-4000-e100-0000000000aa';
SELECT pg_temp.expect_count('birthday changed: a copy being sent is emptied and skipped (key kept), a skipped one deleted',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'friend_birthday' AND dedupe_key = '00000000-0000-4000-e100-0000000000aa:2029'
       AND status = 'skipped' AND NOT data ? 'birthday'$q$, 1);
-- The emptied row survives the next change (it holds the key).
UPDATE public.profile_birthdays SET day = 23 WHERE profile_id = '00000000-0000-4000-e100-0000000000aa';
SELECT pg_temp.expect_count('birthday changed again: the emptied skipped row is not deleted, the key stays held',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'friend_birthday' AND dedupe_key = '00000000-0000-4000-e100-0000000000aa:2029'
       AND status = 'skipped'$q$, 1);
SELECT pg_temp.expect_count('birthday changed: the skipped copy is gone',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'friend_birthday' AND dedupe_key = '00000000-0000-4000-e100-0000000000aa:2030'$q$, 0);
DELETE FROM public.notifications WHERE dedupe_key = '00000000-0000-4000-e100-0000000000aa:2029';
DELETE FROM public.profile_birthdays WHERE profile_id = '00000000-0000-4000-e100-0000000000aa';

-- 7f. A request cancelled then sent again the same day: the skipped row of the
-- first one is revived (delivered_tokens kept), no second row.
INSERT INTO public.device_tokens (token, user_id, platform, locale)
VALUES ('tok-nt-j', '00000000-0000-4000-e100-0000000000aa', 'android', 'fr');
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990020, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000aa', 'pending');
UPDATE public.notifications SET delivered_tokens = ARRAY[public.token_hash('tok-nt-j')]
WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa' AND type = 'friend_request';
DELETE FROM public.friendships WHERE id = 990020;
SELECT pg_temp.expect_count('request cancelled: the row is skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa' AND type = 'friend_request' AND status = 'skipped'$q$, 1);
UPDATE public.notifications SET attempts = 2, last_error = 'x'
WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa' AND type = 'friend_request';
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990021, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000aa', 'pending');
SELECT pg_temp.expect_count('request sent again the same day: the skipped row is revived, tokens kept',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa' AND type = 'friend_request'
       AND status = 'pending' AND attempts = 0 AND last_error IS NULL
       AND delivered_tokens = ARRAY[public.token_hash('tok-nt-j')]$q$, 1);
SELECT pg_temp.expect_count('request sent again: still one row',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa' AND type = 'friend_request'$q$, 1);
DELETE FROM public.friendships WHERE id = 990021;
DELETE FROM public.notifications WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa';

-- 7f2. A request accepted before its notification went out is skipped (pending
-- and failed rows); the friend_accepted row for the requester is not touched.
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990023, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000aa', 'pending');
SELECT pg_temp.expect_count('setup: a pending friend_request for J',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa' AND type = 'friend_request' AND status = 'pending'$q$, 1);
UPDATE public.friendships SET status = 'accepted' WHERE id = 990023;
SELECT pg_temp.expect_count('request accepted before it went out: the friend_request is skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa' AND type = 'friend_request' AND status = 'skipped'$q$, 1);
DELETE FROM public.friendships WHERE id = 990023;
DELETE FROM public.notifications WHERE recipient_id IN ('00000000-0000-4000-e100-0000000000aa', '00000000-0000-4000-e100-0000000000a1');
-- A failed one too.
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990024, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000aa', 'pending');
UPDATE public.notifications SET status = 'failed', attempts = 1
WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa' AND type = 'friend_request';
UPDATE public.friendships SET status = 'accepted' WHERE id = 990024;
SELECT pg_temp.expect_count('request accepted: a failed friend_request is skipped too',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e100-0000000000aa' AND type = 'friend_request' AND status = 'skipped'$q$, 1);
DELETE FROM public.friendships WHERE id = 990024;
DELETE FROM public.notifications WHERE recipient_id IN ('00000000-0000-4000-e100-0000000000aa', '00000000-0000-4000-e100-0000000000a1');

-- 7g. Unfriending: the unsent friend_birthday rows between the two are deleted, the sent ones emptied.
DELETE FROM public.notifications WHERE type = 'friend_birthday';
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (990022, '00000000-0000-4000-e100-0000000000a1', '00000000-0000-4000-e100-0000000000aa', 'accepted');
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, status) VALUES
  ('00000000-0000-4000-e100-0000000000a1', 'friend_birthday', '00000000-0000-4000-e100-0000000000aa:2026',
   '{"friend_id": "00000000-0000-4000-e100-0000000000aa"}', 'sent'),
  ('00000000-0000-4000-e100-0000000000aa', 'friend_birthday', '00000000-0000-4000-e100-0000000000a1:2026',
   '{"friend_id": "00000000-0000-4000-e100-0000000000a1"}', 'pending'),
  ('00000000-0000-4000-e100-0000000000aa', 'friend_birthday', '00000000-0000-4000-e100-0000000000b1:2026',
   '{"friend_id": "00000000-0000-4000-e100-0000000000b1"}', 'sent'),
  ('00000000-0000-4000-e100-0000000000a1', 'friend_birthday', '00000000-0000-4000-e100-0000000000aa:2027',
   '{"friend_id": "00000000-0000-4000-e100-0000000000aa", "friend_pseudo": "nt_j", "birthday": "2027-12-20"}', 'sending'),
  ('00000000-0000-4000-e100-0000000000aa', 'friend_birthday', '00000000-0000-4000-e100-0000000000a1:2027',
   '{"friend_id": "00000000-0000-4000-e100-0000000000a1", "birthday": "2027-12-20"}', 'skipped'),
  ('00000000-0000-4000-e100-0000000000aa', 'friend_birthday', '00000000-0000-4000-e100-0000000000a1:2028',
   '{"friend_id": "00000000-0000-4000-e100-0000000000a1"}', 'failed');
DELETE FROM public.friendships WHERE id = 990022;
SELECT pg_temp.expect_count('unfriended: the unsent birthday row is deleted, the sent one emptied with its key, another friend row stays',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'friend_birthday'$q$, 3);
SELECT pg_temp.expect_count('unfriended: a row being sent is emptied and skipped (key kept), skipped and failed ones are deleted',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'friend_birthday' AND status = 'skipped'
       AND dedupe_key = '00000000-0000-4000-e100-0000000000aa:2027'
       AND data = '{"friend_id": "00000000-0000-4000-e100-0000000000aa"}'$q$, 1);
SELECT pg_temp.expect_count('unfriended: the sent row holds no date nor name any more',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'friend_birthday' AND recipient_id = '00000000-0000-4000-e100-0000000000a1'
       AND dedupe_key = '00000000-0000-4000-e100-0000000000aa:2026'
       AND data = '{"friend_id": "00000000-0000-4000-e100-0000000000aa"}'$q$, 1);
DELETE FROM public.notifications WHERE type = 'friend_birthday';

-- 7h. Rows are purged on the ids carried in data alone: the removal that
-- linked them can be gone already.
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data) VALUES
  ('00000000-0000-4000-e100-0000000000a9', 'booked_wish_removed', 'gone-removal',
   '{"owner_id": "00000000-0000-4000-e100-0000000000aa", "owner_pseudo": "nt_j", "wish_name": "w", "wishlist_name": "l"}');
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, status) VALUES
  ('00000000-0000-4000-e100-0000000000a9', 'friend_birthday', '00000000-0000-4000-e100-0000000000aa:2026',
   '{"friend_id": "00000000-0000-4000-e100-0000000000aa"}', 'sent');
DELETE FROM auth.users WHERE id = '00000000-0000-4000-e100-0000000000aa';
SELECT pg_temp.expect_count('account deleted: an emptied friend_birthday row about it goes too',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'friend_birthday'$q$, 0);
SELECT pg_temp.expect_count('account deleted: a removal row whose removal is long gone goes too',
  $q$SELECT count(*) FROM public.notifications WHERE dedupe_key = 'gone-removal'$q$, 0);

-- 8. Account deletion removes the queue of the person.
DELETE FROM public.profiles WHERE id = '00000000-0000-4000-e100-0000000000e1';
SELECT pg_temp.expect_count('account deletion removes its notifications',
  $q$SELECT count(*) FROM public.notifications WHERE recipient_id = '00000000-0000-4000-e100-0000000000e1'$q$, 0);

-- 9. Purge.
DELETE FROM public.notifications;
INSERT INTO public.notifications (recipient_id, type, data, dedupe_key, status, created_at) VALUES
  ('00000000-0000-4000-e100-0000000000a1', 'christmas_reminder', '{}', 'p1', 'sent',    now() - interval '91 days'),
  ('00000000-0000-4000-e100-0000000000a1', 'christmas_reminder', '{}', 'p2', 'skipped', now() - interval '91 days'),
  ('00000000-0000-4000-e100-0000000000a1', 'christmas_reminder', '{}', 'p3', 'sent',    now() - interval '10 days'),
  ('00000000-0000-4000-e100-0000000000a1', 'christmas_reminder', '{}', 'p4', 'pending', now() - interval '91 days'),
  ('00000000-0000-4000-e100-0000000000a1', 'christmas_reminder', '{}', 'p5', 'failed',  now() - interval '91 days');
SELECT pg_temp.expect_value('purge deletes every row older than 90 days, whatever its status',
  $q$SELECT public.purge_old_notifications()::text$q$, '4');
SELECT pg_temp.expect_value('purge keeps recent rows',
  $q$SELECT string_agg(dedupe_key, ',' ORDER BY dedupe_key) FROM public.notifications$q$, 'p3');
SELECT pg_temp.expect_value('a second purge deletes nothing',
  $q$SELECT public.purge_old_notifications()::text$q$, '0');
SELECT pg_temp.expect_value('purge job is scheduled',
  $q$SELECT schedule FROM cron.job WHERE jobname = 'purge-old-notifications'$q$, '37 3 * * *');

ROLLBACK;
