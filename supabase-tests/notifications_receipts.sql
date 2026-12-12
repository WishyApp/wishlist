-- Rules of the receipt request notifications (20261208110001): the owner is
-- told of a request, the booker of a "received" answer, once per request and
-- per answer.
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


-- Fixtures. O owns the wishlist 993100 (bookings shown to O), A and B book.
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-e300-0000000000a1'), ('00000000-0000-4000-e300-0000000000a2'), ('00000000-0000-4000-e300-0000000000a3');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e300-0000000000a1', 'nr_owner'), ('00000000-0000-4000-e300-0000000000a2', 'nr_a'), ('00000000-0000-4000-e300-0000000000a3', 'nr_b');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility, can_owner_see_taken_wish) VALUES
  (993100, 'Birthday', '00000000-0000-4000-e300-0000000000a1', '#FFFFFF', '00000000-0000-4000-e300-0000000000a1', 'public', true);
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (993001, 'Lamp', '', 1, 993100, '00000000-0000-4000-e300-0000000000a1'),
  (993002, 'Cups', '', 1, 993100, '00000000-0000-4000-e300-0000000000a1'),
  (993003, 'Book', '', 1, 993100, '00000000-0000-4000-e300-0000000000a1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (993001, '00000000-0000-4000-e300-0000000000a2', 1),
  (993002, '00000000-0000-4000-e300-0000000000a2', 1),
  (993003, '00000000-0000-4000-e300-0000000000a3', 1);

-- Everybody registered a device (a person without one is never queued).
INSERT INTO public.device_tokens (token, user_id, platform, locale)
SELECT 'tok-' || right(p.id::text, 4), p.id, 'ios', 'fr'
FROM public.profiles p WHERE p.pseudo LIKE 'nr\_%';

-- 1. A request notifies the owner; asking again while waiting does not.
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a2');
SELECT public.request_receipt_confirmation(993001) AS r1 \gset
RESET ROLE;
SELECT pg_temp.expect_count('request notifies the owner',
  format($q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000a1' AND type = 'receipt_requested'
       AND data ->> 'booker_pseudo' = 'nr_a'
       AND data ->> 'wish_id' = '993001'
       AND data ->> 'wishlist_id' = '993100'
       AND data ->> 'wish_name' = 'Lamp'
       AND dedupe_key = %L || ':' || (SELECT requested_at::text FROM public.receipt_requests WHERE id = %L)
       AND status = 'pending'$q$, :'r1', :'r1'), 1);
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a2');
SELECT public.request_receipt_confirmation(993001);
RESET ROLE;
SELECT pg_temp.expect_count('asking again while waiting does not notify again',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'receipt_requested'$q$, 1);
SELECT pg_temp.expect_count('a request tells the booker nothing',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'receipt_confirmed'$q$, 0);

-- 2. Answer "not yet": nobody is notified. Too soon, then 3 days later the
-- booker asks again and the owner is notified of the new request.
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a1');
SELECT public.answer_receipt_request(:'r1', false);
RESET ROLE;
SELECT pg_temp.expect_count('answer not_received notifies nobody',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'receipt_confirmed'$q$, 0);
-- Same transaction: now() does not move, so push the first request (and its
-- notification key) back as if it had been made 5 days ago.
UPDATE public.receipt_requests
SET requested_at = now() - interval '5 days', answered_at = now() - interval '4 days'
WHERE id = :'r1';
UPDATE public.notifications
SET dedupe_key = :'r1' || ':' || (now() - interval '5 days')::text
WHERE type = 'receipt_requested';
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a2');
SELECT public.request_receipt_confirmation(993001);
RESET ROLE;
SELECT pg_temp.expect_count('asking again after not_received and 3 days notifies again',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000a1' AND type = 'receipt_requested'$q$, 2);

-- 3. Answer "received": the booker is notified, once.
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a1');
SELECT public.answer_receipt_request(:'r1', true);
RESET ROLE;
SELECT pg_temp.expect_count('answer received notifies the booker',
  format($q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000a2' AND type = 'receipt_confirmed'
       AND data ->> 'owner_pseudo' = 'nr_owner'
       AND data ->> 'wish_id' = '993001'
       AND data ->> 'wishlist_id' = '993100'
       AND data ->> 'wish_name' = 'Lamp'
       AND dedupe_key = %L || ':' || (SELECT answered_at::text FROM public.receipt_requests WHERE id = %L)
       AND status = 'pending'$q$, :'r1', :'r1'), 1);
SELECT pg_temp.expect_count('an answer does not notify the owner',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000a1' AND type = 'receipt_confirmed'$q$, 0);

-- 4. The owner ticking the wish by hand answers received: the booker is told.
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a3');
SELECT public.request_receipt_confirmation(993003) AS r3 \gset
RESET ROLE;
SELECT pg_temp.expect_count('second request notifies the owner too',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000a1' AND type = 'receipt_requested'$q$, 3);
INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity) VALUES
  ('00000000-0000-4000-e300-0000000000a1', 993003, 993100, 1);
SELECT pg_temp.expect_value('the tick answered received',
  format($q$SELECT answer FROM public.receipt_requests WHERE id = %L$q$, :'r3'), 'received');
SELECT pg_temp.expect_count('owner ticking the wish by hand answers received and notifies the booker',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000a3' AND type = 'receipt_confirmed'
       AND data ->> 'wish_name' = 'Book'$q$, 1);

-- 5. A request cancelled by the booker takes its pending notification with it.
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a2');
SELECT public.request_receipt_confirmation(993002) AS r2 \gset
RESET ROLE;
SELECT pg_temp.expect_count('setup: the request on Cups is pending',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'receipt_requested' AND status = 'pending' AND data ->> 'wish_id' = '993002'$q$, 1);
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a2');
SELECT public.cancel_receipt_request(993002);
RESET ROLE;
SELECT pg_temp.expect_count('cancel_receipt_request skips the pending notification',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'receipt_requested' AND status = 'skipped' AND data ->> 'wish_id' = '993002'$q$, 1);
SELECT pg_temp.expect_count('cancel_receipt_request: the other requests keep their status',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'receipt_requested' AND status = 'pending'$q$, 3);

-- Same on any deletion of the request (archiving, wish deleted), and a
-- notification claimed by send-push is left alone.
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a2');
SELECT public.request_receipt_confirmation(993002);
RESET ROLE;
UPDATE public.notifications SET status = 'sending'
WHERE type = 'receipt_requested' AND data ->> 'wish_id' = '993002' AND status = 'pending';
DELETE FROM public.receipt_requests WHERE wish_id = 993002;
SELECT pg_temp.expect_count('a claimed notification is not skipped by the deletion',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'receipt_requested' AND status = 'sending' AND data ->> 'wish_id' = '993002'$q$, 1);
DELETE FROM public.receipt_requests WHERE wish_id = 993001;
SELECT pg_temp.expect_count('a request deleted directly skips its pending notifications',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'receipt_requested' AND status = 'skipped' AND data ->> 'wish_id' = '993001'$q$, 2);

-- 6. No device token, no row: the owner has none.
DELETE FROM public.device_tokens WHERE user_id = '00000000-0000-4000-e300-0000000000a1';
DELETE FROM public.notifications;
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a2');
SELECT public.request_receipt_confirmation(993002);
RESET ROLE;
SELECT pg_temp.expect_count('owner without token: the request queues nothing',
  $q$SELECT count(*) FROM public.notifications$q$, 0);

-- 7. An answer "received" undone (the request is deleted) takes its pending
-- receipt_confirmed with it; a claimed one stays.
INSERT INTO public.device_tokens (token, user_id, platform, locale)
VALUES ('tok-nr-owner', '00000000-0000-4000-e300-0000000000a1', 'ios', 'fr');
DELETE FROM public.notifications;
DELETE FROM public.receipt_requests WHERE wish_id = 993002;
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a2');
SELECT public.request_receipt_confirmation(993002);
RESET ROLE;
UPDATE public.receipt_requests SET answer = 'received', answered_at = now() WHERE wish_id = 993002;
SELECT pg_temp.expect_count('setup: a pending receipt_confirmed for the booker',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'receipt_confirmed' AND status = 'pending'$q$, 1);
DELETE FROM public.receipt_requests WHERE wish_id = 993002;
SELECT pg_temp.expect_count('request deleted: the pending receipt_confirmed is skipped',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'receipt_confirmed' AND status = 'skipped'$q$, 1);

-- 7b. A cancelled request leaves its skipped receipt_confirmed behind: it goes
-- with the booker's account, found on booker_id alone (the request is gone).
SELECT pg_temp.expect_count('setup: the skipped receipt_confirmed carries the ids',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'receipt_confirmed' AND status = 'skipped'
       AND data ->> 'booker_id' = '00000000-0000-4000-e300-0000000000a2'
       AND data ->> 'owner_id' = '00000000-0000-4000-e300-0000000000a1'$q$, 1);
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-e300-0000000000a4');
INSERT INTO public.profiles (id, pseudo) VALUES ('00000000-0000-4000-e300-0000000000a4', 'nr_d');
UPDATE public.notifications SET data = data || '{"booker_id": "00000000-0000-4000-e300-0000000000a4"}'
WHERE type = 'receipt_confirmed';
DELETE FROM auth.users WHERE id = '00000000-0000-4000-e300-0000000000a4';
SELECT pg_temp.expect_count('booker account deleted: its row survives its cancelled request no more',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'receipt_confirmed'$q$, 0);

-- 8. Account deleted: the receipt rows of the others that carry its pseudo go.
DELETE FROM public.notifications;
SELECT pg_temp.act_as('00000000-0000-4000-e300-0000000000a2');
SELECT public.request_receipt_confirmation(993002);
RESET ROLE;
SELECT pg_temp.expect_count('setup: the owner holds a receipt_requested from A',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'receipt_requested' AND data ->> 'booker_pseudo' = 'nr_a'$q$, 1);
DELETE FROM auth.users WHERE id = '00000000-0000-4000-e300-0000000000a2';
SELECT pg_temp.expect_count('booker account deleted: the owner keeps nothing of it',
  $q$SELECT count(*) FROM public.notifications WHERE data::text LIKE '%nr_a%'$q$, 0);

ROLLBACK;
