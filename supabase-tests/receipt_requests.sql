-- Rules of receipt_requests (20261206173000_receipt_requests).
--
-- A booker asks the owner of a wish to confirm they received it; the owner
-- answers. Who may send, withdraw, answer and read a request, what an answer
-- records in user_completed_wishs, and what goes with the booking.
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

-- No after-the-party window (see booked_wish_removals.sql): a removal is
-- recorded whatever the day the test runs.
CREATE OR REPLACE FUNCTION public.paris_today()
RETURNS date LANGUAGE sql STABLE AS $$ SELECT DATE '2026-06-01' $$;

-- Fixtures. O owns the wishlist (bookings hidden from O), A and B book, C is
-- a stranger.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-e000-0000000000a1'),
  ('00000000-0000-4000-e000-0000000000a2'),
  ('00000000-0000-4000-e000-0000000000a3'),
  ('00000000-0000-4000-e000-0000000000a4');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e000-0000000000a1', 'rr_owner'),
  ('00000000-0000-4000-e000-0000000000a2', 'rr_a'),
  ('00000000-0000-4000-e000-0000000000a3', NULL),
  ('00000000-0000-4000-e000-0000000000a4', 'rr_c');

-- W1 (quantity 1, booked by A), W2 (quantity 2, booked 1 by A and 1 by B),
-- W3 (received by O, booked by B), W4 (O's own booking).
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (990001, 'Birthday', '00000000-0000-4000-e000-0000000000a1', '#FFFFFF', '00000000-0000-4000-e000-0000000000a1', 'public');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (991001, 'W1 lamp', '', 1, 990001, '00000000-0000-4000-e000-0000000000a1'),
  (991002, 'W2 cups', '', 2, 990001, '00000000-0000-4000-e000-0000000000a1'),
  (991003, 'W3 book', '', 1, 990001, '00000000-0000-4000-e000-0000000000a1'),
  (991004, 'W4 pen',  '', 1, 990001, '00000000-0000-4000-e000-0000000000a1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (991001, '00000000-0000-4000-e000-0000000000a2', 1),
  (991002, '00000000-0000-4000-e000-0000000000a2', 1),
  (991002, '00000000-0000-4000-e000-0000000000a3', 1),
  (991003, '00000000-0000-4000-e000-0000000000a3', 1),
  (991004, '00000000-0000-4000-e000-0000000000a1', 1);
INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity) VALUES
  ('00000000-0000-4000-e000-0000000000a1', 991003, 990001, 1);

-- 1. Nobody writes to the table directly, anon calls nothing.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT pg_temp.expect_denied('a booker inserts a request',
  $q$INSERT INTO public.receipt_requests (booker_id, wish_id, owner_id, booker_pseudo, owner_pseudo)
     VALUES ('00000000-0000-4000-e000-0000000000a2', 991001, '00000000-0000-4000-e000-0000000000a1', 'x', 'y')$q$);
SELECT pg_temp.act_as_anon();
SELECT pg_temp.expect_denied('anon sends a request',
  $q$SELECT public.request_receipt_confirmation(991001)$q$);
SELECT pg_temp.expect_denied('anon answers a request',
  $q$SELECT public.answer_receipt_request(gen_random_uuid(), true)$q$);
SELECT pg_temp.expect_denied('anon withdraws a request',
  $q$SELECT public.cancel_receipt_request(991001)$q$);
RESET ROLE;

-- 2. Who may send.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a4');
SELECT pg_temp.expect_error('a stranger asks about a wish they did not book',
  $q$SELECT public.request_receipt_confirmation(991001)$q$, 'receipt_request_no_booking');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT pg_temp.expect_error('the owner asks about their own booking',
  $q$SELECT public.request_receipt_confirmation(991004)$q$, 'receipt_request_own_wish');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a3');
SELECT pg_temp.expect_error('B asks about W3, already received',
  $q$SELECT public.request_receipt_confirmation(991003)$q$, 'receipt_request_already_given');
RESET ROLE;

-- 3. A sends on W1: one row, pseudos copied, sending again changes nothing.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT public.request_receipt_confirmation(991001) AS a_w1 \gset
DO $$
BEGIN
  IF public.request_receipt_confirmation(991001)
     <> (SELECT id FROM public.receipt_requests WHERE wish_id = 991001) THEN
    RAISE EXCEPTION 'FAIL sending again created another request';
  END IF;
  RAISE NOTICE 'ok   sending again returns the waiting request';
END $$;
SELECT pg_temp.expect_value('A reads their request',
  $q$SELECT booker_pseudo || '/' || owner_pseudo || '/' || coalesce(answer, 'waiting')
     FROM public.receipt_requests WHERE wish_id = 991001$q$, 'rr_a/rr_owner/waiting');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a4');
SELECT pg_temp.expect_value('a stranger reads no request',
  $q$SELECT count(*)::text FROM public.receipt_requests$q$, '0');
SELECT pg_temp.expect_value('a stranger cannot answer it',
  format($q$SELECT public.answer_receipt_request(%L, true)::text$q$, :'a_w1'), 'false');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT pg_temp.expect_value('the booker cannot answer it',
  format($q$SELECT public.answer_receipt_request(%L, true)::text$q$, :'a_w1'), 'false');
RESET ROLE;

-- 4. B (no pseudo) sends on W2, then withdraws; A sends on W2.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a3');
SELECT public.request_receipt_confirmation(991002) IS NOT NULL AS sent \gset
SELECT pg_temp.expect_value('a missing pseudo is copied as empty',
  $q$SELECT booker_pseudo FROM public.receipt_requests WHERE wish_id = 991002$q$, '');
SELECT public.cancel_receipt_request(991002);
SELECT pg_temp.expect_value('B withdrew their request',
  $q$SELECT count(*)::text FROM public.receipt_requests WHERE wish_id = 991002$q$, '0');
SELECT public.request_receipt_confirmation(991002) IS NOT NULL AS sent \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT public.request_receipt_confirmation(991002) AS a_w2 \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT pg_temp.expect_value('the owner reads the requests on their wishes',
  $q$SELECT string_agg(coalesce(nullif(booker_pseudo, ''), '?') || ':' || wish_id, ',' ORDER BY wish_id, booker_pseudo)
     FROM public.receipt_requests$q$, 'rr_a:991001,?:991002,rr_a:991002');
RESET ROLE;

-- 5. O answers "received" for A on W1: the gift is recorded.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT pg_temp.expect_value('O answers received for W1',
  format($q$SELECT public.answer_receipt_request(%L, true)::text$q$, :'a_w1'), 'true');
SELECT pg_temp.expect_value('answering twice does nothing',
  format($q$SELECT public.answer_receipt_request(%L, false)::text$q$, :'a_w1'), 'false');
RESET ROLE;
SELECT pg_temp.expect_value('W1 answer recorded',
  $q$SELECT answer || '/' || (answered_at IS NOT NULL)::text FROM public.receipt_requests
     WHERE wish_id = 991001$q$, 'received/true');
SELECT pg_temp.expect_value('W1 received by O',
  $q$SELECT quantity::text || '/' || from_wishlist_id FROM public.user_completed_wishs
     WHERE wish_id = 991001 AND user_id = '00000000-0000-4000-e000-0000000000a1'$q$, '1/990001');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT pg_temp.expect_error('A asks again about a confirmed gift',
  $q$SELECT public.request_receipt_confirmation(991001)$q$, 'receipt_request_already_given');
SELECT public.cancel_receipt_request(991001);
SELECT pg_temp.expect_value('withdrawing an answered request keeps it',
  $q$SELECT count(*)::text FROM public.receipt_requests WHERE wish_id = 991001$q$, '1');
RESET ROLE;

-- 6. W2: O answers "received" for A only. The received quantity covers A's
-- booking (1 of 2), not B's.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT pg_temp.expect_value('O answers received for A on W2',
  format($q$SELECT public.answer_receipt_request(%L, true)::text$q$, :'a_w2'), 'true');
RESET ROLE;
SELECT pg_temp.expect_value('W2 received quantity is A''s booking',
  $q$SELECT quantity::text FROM public.user_completed_wishs
     WHERE wish_id = 991002 AND user_id = '00000000-0000-4000-e000-0000000000a1'$q$, '1');

-- 7. B's request on W2: "not yet", then too soon to ask again, then allowed
-- after the delay; "received" then covers both bookings.
SELECT id AS b_w2 FROM public.receipt_requests
WHERE wish_id = 991002 AND booker_id = '00000000-0000-4000-e000-0000000000a3' \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT pg_temp.expect_value('O answers not yet for B on W2',
  format($q$SELECT public.answer_receipt_request(%L, false)::text$q$, :'b_w2'), 'true');
RESET ROLE;
SELECT pg_temp.expect_value('not yet records nothing',
  $q$SELECT quantity::text FROM public.user_completed_wishs
     WHERE wish_id = 991002 AND user_id = '00000000-0000-4000-e000-0000000000a1'$q$, '1');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a3');
SELECT pg_temp.expect_error('B asks again right away',
  $q$SELECT public.request_receipt_confirmation(991002)$q$, 'receipt_request_too_soon');
RESET ROLE;
UPDATE public.receipt_requests SET answered_at = now() - interval '4 days' WHERE id = :'b_w2';
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a3');
SELECT public.request_receipt_confirmation(991002) = :'b_w2' AS same_request \gset
SELECT pg_temp.expect_value('B asks again after the delay: same request, waiting',
  format($q$SELECT (id = %L)::text || '/' || coalesce(answer, 'waiting')
     FROM public.receipt_requests WHERE wish_id = 991002
       AND booker_id = '00000000-0000-4000-e000-0000000000a3'$q$, :'b_w2'), 'true/waiting');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT pg_temp.expect_value('O answers received for B on W2',
  format($q$SELECT public.answer_receipt_request(%L, true)::text$q$, :'b_w2'), 'true');
RESET ROLE;
SELECT pg_temp.expect_value('W2 received quantity covers both bookings',
  $q$SELECT quantity::text FROM public.user_completed_wishs
     WHERE wish_id = 991002 AND user_id = '00000000-0000-4000-e000-0000000000a1'$q$, '2');

-- 8. A received quantity ticked by hand is never lowered nor added to.
UPDATE public.wishs SET quantity = 3 WHERE id = 991003;
UPDATE public.wish_taken_by_user SET quantity = 2
WHERE wish_id = 991003 AND user_id = '00000000-0000-4000-e000-0000000000a3';
-- O had ticked 1, B now booked 2 of 3: not given, B may ask.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a3');
SELECT public.request_receipt_confirmation(991003) AS b_w3 \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT public.answer_receipt_request(:'b_w3', true) AS answered \gset
RESET ROLE;
SELECT pg_temp.expect_value('W3 raised to the confirmed booking, not added',
  $q$SELECT quantity::text FROM public.user_completed_wishs
     WHERE wish_id = 991003 AND user_id = '00000000-0000-4000-e000-0000000000a1'$q$, '2');
UPDATE public.user_completed_wishs SET quantity = 3
WHERE wish_id = 991003 AND user_id = '00000000-0000-4000-e000-0000000000a1';
UPDATE public.receipt_requests SET answer = NULL, answered_at = NULL WHERE id = :'b_w3';
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT public.answer_receipt_request(:'b_w3', true) AS answered \gset
RESET ROLE;
SELECT pg_temp.expect_value('W3 quantity ticked by hand is not lowered',
  $q$SELECT quantity::text FROM public.user_completed_wishs
     WHERE wish_id = 991003 AND user_id = '00000000-0000-4000-e000-0000000000a1'$q$, '3');

-- 9. Removing a wish: the confirmed booker is not alerted, the others are.
-- W5 (quantity 2) booked by A and B, A confirmed, nothing else received...
-- except A's confirmation, which is 1 of 2: the removal still alerts B only.
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (991005, 'W5 socks', '', 2, 990001, '00000000-0000-4000-e000-0000000000a1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (991005, '00000000-0000-4000-e000-0000000000a2', 1),
  (991005, '00000000-0000-4000-e000-0000000000a3', 1);
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT public.request_receipt_confirmation(991005) AS a_w5 \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT public.answer_receipt_request(:'a_w5', true) AS answered \gset
DELETE FROM public.wishs WHERE id = 991005;
RESET ROLE;
SELECT pg_temp.expect_value('removing W5 alerts B only',
  $q$SELECT string_agg(booker_id::text, ',') FROM public.booked_wish_removals WHERE wish_id = 991005$q$,
  '00000000-0000-4000-e000-0000000000a3');
SELECT pg_temp.expect_value('the requests of W5 went with it',
  $q$SELECT count(*)::text FROM public.receipt_requests WHERE wish_id = 991005$q$, '0');

-- 10. A confirmed booking stays; a request goes with its booking.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT pg_temp.expect_error('A cancels the booking O confirmed',
  $q$DELETE FROM public.wish_taken_by_user WHERE wish_id = 991001
     AND user_id = '00000000-0000-4000-e000-0000000000a2'$q$, 'booking_already_received');
RESET ROLE;
SELECT pg_temp.expect_error('the confirmed booking moves to another wish',
  $q$UPDATE public.wish_taken_by_user SET wish_id = 991004
     WHERE wish_id = 991001 AND user_id = '00000000-0000-4000-e000-0000000000a2'$q$,
  'booking_already_received');
-- O unmarks W1: the booking is free again, A asks again then cancels.
DELETE FROM public.user_completed_wishs
WHERE wish_id = 991001 AND user_id = '00000000-0000-4000-e000-0000000000a1';
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT public.request_receipt_confirmation(991001) IS NOT NULL AS sent \gset
DELETE FROM public.wish_taken_by_user WHERE wish_id = 991001
  AND user_id = '00000000-0000-4000-e000-0000000000a2';
RESET ROLE;
SELECT pg_temp.expect_value('cancelling the booking after the unmarking is allowed',
  $q$SELECT count(*)::text FROM public.wish_taken_by_user WHERE wish_id = 991001$q$, '0');
SELECT pg_temp.expect_value('cancelling the booking removes the request',
  $q$SELECT count(*)::text FROM public.receipt_requests WHERE wish_id = 991001$q$, '0');

-- 11. The answers follow the received quantity.
-- W6 (quantity 2) booked 1 by A and 1 by B, both ask.
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (991006, 'W6 plates', '', 2, 990001, '00000000-0000-4000-e000-0000000000a1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (991006, '00000000-0000-4000-e000-0000000000a2', 1),
  (991006, '00000000-0000-4000-e000-0000000000a3', 1);
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT public.request_receipt_confirmation(991006) IS NOT NULL AS sent \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a3');
SELECT public.request_receipt_confirmation(991006) IS NOT NULL AS sent \gset
RESET ROLE;
-- Ticked by hand, 1 of 2: whose gift is unknown, both still wait.
INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity) VALUES
  ('00000000-0000-4000-e000-0000000000a1', 991006, 990001, 1);
SELECT pg_temp.expect_value('a partial tick by hand answers nothing',
  $q$SELECT count(*)::text FROM public.receipt_requests
     WHERE wish_id = 991006 AND answer IS NULL$q$, '2');
-- The wishlist hides the bookings from O: covering them answers nothing
-- either, or O would learn how many the others booked.
UPDATE public.user_completed_wishs SET quantity = 2
WHERE wish_id = 991006 AND user_id = '00000000-0000-4000-e000-0000000000a1';
SELECT pg_temp.expect_value('bookings hidden: a covering tick answers nothing',
  $q$SELECT count(*)::text FROM public.receipt_requests
     WHERE wish_id = 991006 AND answer IS NULL$q$, '2');
-- Bookings shown to O: ticked again, the requests are answered.
DELETE FROM public.user_completed_wishs
WHERE wish_id = 991006 AND user_id = '00000000-0000-4000-e000-0000000000a1';
UPDATE public.wishlists SET can_owner_see_taken_wish = true WHERE id = 990001;
INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity) VALUES
  ('00000000-0000-4000-e000-0000000000a1', 991006, 990001, 2);
UPDATE public.wishlists SET can_owner_see_taken_wish = false WHERE id = 990001;
SELECT pg_temp.expect_value('a tick covering every booking answers received',
  $q$SELECT string_agg(answer || '/' || (answered_at IS NOT NULL)::text, ',')
     FROM public.receipt_requests WHERE wish_id = 991006$q$, 'received/true,received/true');
-- Unmarked: the confirmations no longer hold, A may ask again.
DELETE FROM public.user_completed_wishs
WHERE wish_id = 991006 AND user_id = '00000000-0000-4000-e000-0000000000a1';
SELECT pg_temp.expect_value('unmarking removes the confirmations',
  $q$SELECT count(*)::text FROM public.receipt_requests WHERE wish_id = 991006$q$, '0');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT pg_temp.expect_value('A asks again after the unmarking',
  $q$SELECT (public.request_receipt_confirmation(991006) IS NOT NULL)::text$q$, 'true');
RESET ROLE;
-- W2: A and B confirmed, 2 received. Lowered to 1: below the confirmations.
UPDATE public.user_completed_wishs SET quantity = 1
WHERE wish_id = 991002 AND user_id = '00000000-0000-4000-e000-0000000000a1';
SELECT pg_temp.expect_value('lowering below the confirmations removes them',
  $q$SELECT count(*)::text FROM public.receipt_requests WHERE wish_id = 991002$q$, '0');
-- W3: B confirmed a booking of 2, 3 received. Lowered to 2: still covered.
UPDATE public.user_completed_wishs SET quantity = 2
WHERE wish_id = 991003 AND user_id = '00000000-0000-4000-e000-0000000000a1';
SELECT pg_temp.expect_value('lowering that still covers the confirmations keeps them',
  format($q$SELECT answer FROM public.receipt_requests WHERE id = %L$q$, :'b_w3'), 'received');
-- B may not lower the confirmed booking of W3, may raise it: the raise drops
-- the confirmation.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a3');
SELECT pg_temp.expect_error('B lowers the booking O confirmed',
  $q$UPDATE public.wish_taken_by_user SET quantity = 1
     WHERE wish_id = 991003 AND user_id = '00000000-0000-4000-e000-0000000000a3'$q$,
  'booking_already_received');
RESET ROLE;
-- Room for one more (a received quantity consumes the bookings first).
UPDATE public.wishs SET quantity = 4 WHERE id = 991003;
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a3');
UPDATE public.wish_taken_by_user SET quantity = 3
WHERE wish_id = 991003 AND user_id = '00000000-0000-4000-e000-0000000000a3';
RESET ROLE;
SELECT pg_temp.expect_value('raising a confirmed booking removes the confirmation',
  $q$SELECT count(*)::text FROM public.receipt_requests WHERE wish_id = 991003$q$, '0');

-- A confirmed booking still goes with the account of its booker.
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (991007, 'W7 vase', '', 1, 990001, '00000000-0000-4000-e000-0000000000a1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (991007, '00000000-0000-4000-e000-0000000000a4', 1);
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a4');
SELECT public.request_receipt_confirmation(991007) AS c_w7 \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT public.answer_receipt_request(:'c_w7', true) AS answered \gset
RESET ROLE;
DELETE FROM auth.users WHERE id = '00000000-0000-4000-e000-0000000000a4';
SELECT pg_temp.expect_value('deleting the account of a confirmed booker is allowed',
  $q$SELECT count(*)::text FROM public.wish_taken_by_user WHERE wish_id = 991007$q$, '0');

-- 12. Archiving a wishlist withdraws its waiting requests.
-- W8 (quantity 2, list 990002) booked 1 by A, 1 by B. A waits, B was told
-- "not yet".
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (990002, 'Christmas', '00000000-0000-4000-e000-0000000000a1', '#FFFFFF', '00000000-0000-4000-e000-0000000000a1', 'public');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (991008, 'W8 mugs', '', 2, 990002, '00000000-0000-4000-e000-0000000000a1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (991008, '00000000-0000-4000-e000-0000000000a2', 1),
  (991008, '00000000-0000-4000-e000-0000000000a3', 1);
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT public.request_receipt_confirmation(991008) AS a_w8 \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a3');
SELECT public.request_receipt_confirmation(991008) AS b_w8 \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT public.answer_receipt_request(:'b_w8', false) AS answered \gset
RESET ROLE;
UPDATE public.wishlists SET deleted_at = now() WHERE id = 990002;
SELECT pg_temp.expect_value('archiving keeps only the answered requests',
  $q$SELECT string_agg(coalesce(answer, 'waiting'), ',') FROM public.receipt_requests
     WHERE wish_id = 991008$q$, 'not_received');
-- A request left waiting there (a screen still open): nothing to answer.
INSERT INTO public.receipt_requests (id, booker_id, wish_id, owner_id, booker_pseudo, owner_pseudo)
VALUES (:'a_w8', '00000000-0000-4000-e000-0000000000a2', 991008,
        '00000000-0000-4000-e000-0000000000a1', 'rr_a', 'rr_owner');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT pg_temp.expect_value('a request on an archived wishlist cannot be answered',
  format($q$SELECT public.answer_receipt_request(%L, true)::text$q$, :'a_w8'), 'false');
RESET ROLE;

-- 13. Collaborative wishlist (990003): K is an accepted collaborator of O,
-- a co-beneficiary. W9 (quantity 1) booked by A; W10 booked by K before
-- joining.
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-e000-0000000000a5');
INSERT INTO public.profiles (id, pseudo) VALUES ('00000000-0000-4000-e000-0000000000a5', 'rr_k');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (990003, 'Housewarming', '00000000-0000-4000-e000-0000000000a1', '#FFFFFF', '00000000-0000-4000-e000-0000000000a1', 'public');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (991009, 'W9 toaster', '', 1, 990003, '00000000-0000-4000-e000-0000000000a1'),
  (991010, 'W10 kettle', '', 1, 990003, '00000000-0000-4000-e000-0000000000a1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (991009, '00000000-0000-4000-e000-0000000000a2', 1),
  (991010, '00000000-0000-4000-e000-0000000000a5', 1);
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, responded_at, invited_by) VALUES
  (990003, '00000000-0000-4000-e000-0000000000a5', 'accepted', now(), '00000000-0000-4000-e000-0000000000a1');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a5');
SELECT pg_temp.expect_error('a collaborator asks about a wish of their wishlist',
  $q$SELECT public.request_receipt_confirmation(991010)$q$, 'receipt_request_own_wish');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a2');
SELECT public.request_receipt_confirmation(991009) AS a_w9 \gset
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000a1');
SELECT public.answer_receipt_request(:'a_w9', true) AS answered \gset
RESET ROLE;
SELECT pg_temp.expect_value('"received" is received by every member, marked by O',
  $q$SELECT string_agg(p.pseudo || ':' || c.quantity || ':' || cb.pseudo, ',' ORDER BY p.pseudo)
     FROM public.user_completed_wishs c
     JOIN public.profiles p ON p.id = c.user_id
     JOIN public.profiles cb ON cb.id = c.completed_by
     WHERE c.wish_id = 991009$q$, 'rr_k:1:rr_owner,rr_owner:1:rr_owner');
SELECT pg_temp.expect_value('the reception is in the activity of the wishlist',
  $q$SELECT count(*)::text FROM public.wishlist_activities
     WHERE wishlist_id = 990003 AND action = 'wish_completed' AND wish_id = 991009$q$, '1');

-- 14. Table settings.
DO $$
BEGIN
  IF (SELECT relreplident FROM pg_class
      WHERE oid = 'public.receipt_requests'::regclass) <> 'f' THEN
    RAISE EXCEPTION 'FAIL receipt_requests must be REPLICA IDENTITY FULL';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'receipt_requests'
  ) THEN
    RAISE EXCEPTION 'FAIL receipt_requests must be in the supabase_realtime publication';
  END IF;
  RAISE NOTICE 'ok   receipt_requests is REPLICA IDENTITY FULL and published';
END $$;

ROLLBACK;
