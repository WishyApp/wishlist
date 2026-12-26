-- Rules of the group gift (20261213120000_group_gift_mode,
-- 20261213120001_wish_contributions, 20261213120002_group_gift_removals).
--
-- Who may pledge on a group gift, the target and the received wish, what the
-- table and get_group_gift_progress let each user read, the mode and currency
-- locks, the constraints of wishs, and the alerts of a removed group gift.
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

-- Expects a denial: a missing privilege, or a row refused by RLS (both are
-- insufficient_privilege).
CREATE FUNCTION pg_temp.expect_denied(label text, statement text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE EXCEPTION 'FAIL %: allowed, expected a denial', label;
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'ok   % (denied)', label;
END $$;

CREATE FUNCTION pg_temp.expect_ok(label text, statement text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE NOTICE 'ok   % (allowed)', label;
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

-- Fixtures. O owns the wishlists (bookings hidden from O), A and B are
-- friends who pledge, C is an accepted collaborator of WL1, D a stranger.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-e000-0000000006a1'),
  ('00000000-0000-4000-e000-0000000006a2'),
  ('00000000-0000-4000-e000-0000000006a3'),
  ('00000000-0000-4000-e000-0000000006a4'),
  ('00000000-0000-4000-e000-0000000006a5');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e000-0000000006a1', 'gg_owner'),
  ('00000000-0000-4000-e000-0000000006a2', 'gg_a'),
  ('00000000-0000-4000-e000-0000000006a3', 'gg_b'),
  ('00000000-0000-4000-e000-0000000006a4', 'gg_c'),
  ('00000000-0000-4000-e000-0000000006a5', 'gg_d');

-- WL1 public, WL2 private, WL3 public but closed, WL4 public (turned private
-- below).
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility, is_closed) VALUES
  (996001, 'GG birthday', '00000000-0000-4000-e000-0000000006a1', '#FFFFFF', '00000000-0000-4000-e000-0000000006a1', 'public', false),
  (996002, 'GG private',  '00000000-0000-4000-e000-0000000006a1', '#FFFFFF', '00000000-0000-4000-e000-0000000006a1', 'private', false),
  (996003, 'GG closed',   '00000000-0000-4000-e000-0000000006a1', '#FFFFFF', '00000000-0000-4000-e000-0000000006a1', 'public', true),
  (996004, 'GG later',    '00000000-0000-4000-e000-0000000006a1', '#FFFFFF', '00000000-0000-4000-e000-0000000006a1', 'public', false);
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, responded_at) VALUES
  (996001, '00000000-0000-4000-e000-0000000006a4', 'accepted', now());

-- W1 group gift of 100, W2 plain wish, W3 group gift of a private list, W4 of
-- a closed list, W5 group gift received below, W6 plain wish booked by A,
-- W7 group gift of WL4.
INSERT INTO public.wishs (id, name, description, price, quantity, wishlist_id, updated_by, funding_mode) VALUES
  (997001, 'W1 bike',   '', 100, 1, 996001, '00000000-0000-4000-e000-0000000006a1', 'group_gift'),
  (997002, 'W2 mug',    '', 30,  1, 996001, '00000000-0000-4000-e000-0000000006a1', 'booking'),
  (997003, 'W3 camera', '', 50,  1, 996002, '00000000-0000-4000-e000-0000000006a1', 'group_gift'),
  (997004, 'W4 tent',   '', 50,  1, 996003, '00000000-0000-4000-e000-0000000006a1', 'group_gift'),
  (997005, 'W5 drone',  '', 50,  1, 996001, '00000000-0000-4000-e000-0000000006a1', 'group_gift'),
  (997006, 'W6 lamp',   '', 40,  1, 996001, '00000000-0000-4000-e000-0000000006a1', 'booking'),
  (997007, 'W7 watch',  '', 20,  1, 996004, '00000000-0000-4000-e000-0000000006a1', 'group_gift');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (997006, '00000000-0000-4000-e000-0000000006a2', 1);
-- A and B have a device: a push would be queued for them (enqueue_notification).
INSERT INTO public.device_tokens (token, user_id, platform, locale) VALUES
  ('gg-tok-a', '00000000-0000-4000-e000-0000000006a2', 'ios', 'fr'),
  ('gg-tok-b', '00000000-0000-4000-e000-0000000006a3', 'android', 'fr');

-- 1. Catalog: replica identity, publication, column privileges.
DO $$
BEGIN
  IF (SELECT relreplident FROM pg_class WHERE oid = 'public.wish_contributions'::regclass) <> 'f' THEN
    RAISE EXCEPTION 'FAIL wish_contributions must be REPLICA IDENTITY FULL (Realtime filters on DELETE)';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
     WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'wish_contributions'
  ) THEN
    RAISE EXCEPTION 'FAIL wish_contributions must be in the supabase_realtime publication';
  END IF;
  IF has_column_privilege('authenticated', 'public.wish_contributions', 'amount', 'SELECT') THEN
    RAISE EXCEPTION 'FAIL authenticated must not select wish_contributions.amount (Realtime sends what it may select)';
  END IF;
  IF NOT has_column_privilege('authenticated', 'public.wish_contributions', 'id', 'SELECT') THEN
    RAISE EXCEPTION 'FAIL authenticated must select wish_contributions.id (Realtime needs the primary key)';
  END IF;
  IF has_column_privilege('authenticated', 'public.wish_contributions', 'currency', 'SELECT') THEN
    RAISE EXCEPTION 'FAIL authenticated reads every column but amount and currency';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger
     WHERE tgname = 'lock_wish_on_completion'
       AND tgrelid = 'public.user_completed_wishs'::regclass
  ) THEN
    RAISE EXCEPTION 'FAIL marking a wish received must take the lock of the wish (lock_wish_on_completion)';
  END IF;
  RAISE NOTICE 'ok   catalog of wish_contributions';
END $$;

-- 2. anon reaches nothing.
SELECT pg_temp.act_as_anon();
SELECT pg_temp.expect_denied('anon reads the pledges',
  $q$SELECT id FROM public.wish_contributions$q$);
SELECT pg_temp.expect_denied('anon pledges',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997001, '00000000-0000-4000-e000-0000000006a2', 10, 'EUR')$q$);
SELECT pg_temp.expect_denied('anon reads a progress',
  $q$SELECT * FROM public.get_group_gift_progress(ARRAY[997001::bigint])$q$);
RESET ROLE;

-- 3. Who may pledge.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a2');
SELECT pg_temp.expect_ok('A pledges 40 on W1',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997001, '00000000-0000-4000-e000-0000000006a2', 40, 'EUR')$q$);
SELECT pg_temp.expect_error('A pledges a second time on W1',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997001, '00000000-0000-4000-e000-0000000006a2', 5, 'EUR')$q$,
  'duplicate key value violates unique constraint "wish_contributions_user_id_wish_id_key"');
SELECT pg_temp.expect_denied('A pledges for B',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997001, '00000000-0000-4000-e000-0000000006a3', 5, 'EUR')$q$);
SELECT pg_temp.expect_denied('A pledges on a plain wish',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997002, '00000000-0000-4000-e000-0000000006a2', 5, 'EUR')$q$);
SELECT pg_temp.expect_denied('A pledges on a private list',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997003, '00000000-0000-4000-e000-0000000006a2', 5, 'EUR')$q$);
SELECT pg_temp.expect_denied('A pledges on a closed list',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997004, '00000000-0000-4000-e000-0000000006a2', 5, 'EUR')$q$);
SELECT pg_temp.expect_error('A pledges 0',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997005, '00000000-0000-4000-e000-0000000006a2', 0, 'USD')$q$,
  'new row for relation "wish_contributions" violates check constraint "wish_contributions_amount_positive"');
SELECT pg_temp.expect_error('A pledges in another currency than the wish',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997005, '00000000-0000-4000-e000-0000000006a2', 5, 'USD')$q$,
  'group_gift_currency_changed');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a1');
SELECT pg_temp.expect_denied('the owner pledges on their own wish',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997001, '00000000-0000-4000-e000-0000000006a1', 5, 'EUR')$q$);
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a4');
SELECT pg_temp.expect_denied('a collaborator pledges',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997001, '00000000-0000-4000-e000-0000000006a4', 5, 'EUR')$q$);
RESET ROLE;

-- 4. Nobody books a group gift: RLS for the app, the trigger for a write
-- that would get past it.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a3');
SELECT pg_temp.expect_denied('B books a group gift',
  $q$INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES (997001, '00000000-0000-4000-e000-0000000006a3', 1)$q$);
RESET ROLE;
SELECT pg_temp.expect_error('a booking on a group gift past RLS',
  $q$INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES (997001, '00000000-0000-4000-e000-0000000006a3', 1)$q$,
  'wish_is_group_gift');

-- 5. Target of 100.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a3');
SELECT pg_temp.expect_error('B pledges 70 (40 + 70 > 100)',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997001, '00000000-0000-4000-e000-0000000006a3', 70, 'EUR')$q$,
  'group_gift_over_target');
SELECT pg_temp.expect_ok('B pledges 60 (target reached)',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997001, '00000000-0000-4000-e000-0000000006a3', 60, 'EUR')$q$);
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a2');
SELECT pg_temp.expect_ok('A lowers to 30',
  $q$UPDATE public.wish_contributions SET amount = 30 WHERE wish_id = 997001 AND user_id = '00000000-0000-4000-e000-0000000006a2'$q$);
SELECT pg_temp.expect_error('A raises to 41 (41 + 60 > 100)',
  $q$UPDATE public.wish_contributions SET amount = 41 WHERE wish_id = 997001 AND user_id = '00000000-0000-4000-e000-0000000006a2'$q$,
  'group_gift_over_target');
SELECT pg_temp.expect_value('W1 keeps the two pledges',
  $q$SELECT count(*) FROM public.wish_contributions WHERE wish_id = 997001$q$, '2');
RESET ROLE;

-- 6. What the table lets each user read: rows, never the amount.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a2');
SELECT pg_temp.expect_denied('A reads an amount through the table',
  $q$SELECT amount FROM public.wish_contributions$q$);
SELECT pg_temp.expect_denied('A reads a currency through the table',
  $q$SELECT currency FROM public.wish_contributions$q$);
SELECT pg_temp.expect_denied('A selects every column (select=*)',
  $q$SELECT * FROM public.wish_contributions$q$);
SELECT pg_temp.expect_value('A reads the two pledgers of W1 (public list)',
  $q$SELECT count(*) FROM public.wish_contributions WHERE wish_id = 997001$q$, '2');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a5');
SELECT pg_temp.expect_value('a stranger reads the pledgers of a public list',
  $q$SELECT count(*) FROM public.wish_contributions WHERE wish_id = 997001$q$, '2');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a1');
SELECT pg_temp.expect_value('the owner hiding the bookings reads no pledger',
  $q$SELECT count(*) FROM public.wish_contributions$q$, '0');
SELECT pg_temp.expect_value('nor the profile of a pledger',
  $q$SELECT public.can_read_profile('00000000-0000-4000-e000-0000000006a3')::text$q$, 'false');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a4');
SELECT pg_temp.expect_value('nor a collaborator',
  $q$SELECT count(*) FROM public.wish_contributions$q$, '0');
RESET ROLE;

-- 7. get_group_gift_progress.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a2');
SELECT pg_temp.expect_value('A reads the progress of W1 and their own amount',
  $q$SELECT format('%s|%s|%s', contributed, contributors, my_amount)
     FROM public.get_group_gift_progress(ARRAY[997001, 997002]::bigint[])$q$, '90.000|2|30.000');
SELECT pg_temp.expect_value('a plain wish gives no row',
  $q$SELECT count(*) FROM public.get_group_gift_progress(ARRAY[997002]::bigint[])$q$, '0');
SELECT pg_temp.expect_value('a wish A cannot read gives no row',
  $q$SELECT count(*) FROM public.get_group_gift_progress(ARRAY[997003]::bigint[])$q$, '0');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a5');
SELECT pg_temp.expect_value('a stranger reads the total, no amount of their own',
  $q$SELECT format('%s|%s|%s', contributed, contributors, coalesce(my_amount::text, 'none'))
     FROM public.get_group_gift_progress(ARRAY[997001]::bigint[])$q$, '90.000|2|none');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a1');
SELECT pg_temp.expect_value('the owner hiding the bookings gets a row without progress',
  $q$SELECT format('%s|%s|%s', coalesce(contributed::text, 'hidden'), coalesce(contributors::text, 'hidden'), coalesce(my_amount::text, 'none'))
     FROM public.get_group_gift_progress(ARRAY[997001]::bigint[])$q$, 'hidden|hidden|none');
RESET ROLE;
UPDATE public.wishlists SET can_owner_see_taken_wish = true WHERE id = 996001;
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a1');
SELECT pg_temp.expect_value('the owner showing the bookings reads the progress',
  $q$SELECT format('%s|%s', contributed, contributors)
     FROM public.get_group_gift_progress(ARRAY[997001]::bigint[])$q$, '90.000|2');
SELECT pg_temp.expect_value('and the pledgers',
  $q$SELECT count(*) FROM public.wish_contributions WHERE wish_id = 997001$q$, '2');
SELECT pg_temp.expect_value('and the profile of a pledger',
  $q$SELECT public.can_read_profile('00000000-0000-4000-e000-0000000006a3')::text$q$, 'true');
SELECT pg_temp.expect_denied('but never an amount',
  $q$SELECT amount FROM public.wish_contributions$q$);
RESET ROLE;
UPDATE public.wishlists SET can_owner_see_taken_wish = false WHERE id = 996001;

-- 8. Mode, currency and price of a wish, as its owner.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a1');
SELECT pg_temp.expect_error('a group gift with pledges goes back to bookings',
  $q$UPDATE public.wishs SET funding_mode = 'booking' WHERE id = 997001$q$,
  'group_gift_has_contributions');
SELECT pg_temp.expect_error('a group gift with pledges changes its currency',
  $q$UPDATE public.wishs SET currency = 'USD' WHERE id = 997001$q$,
  'group_gift_currency_locked');
SELECT pg_temp.expect_error('a booked wish becomes a group gift',
  $q$UPDATE public.wishs SET funding_mode = 'group_gift' WHERE id = 997006$q$,
  'wish_has_bookings');
SELECT pg_temp.expect_ok('a plain wish nobody booked becomes a group gift, with a pot',
  $q$UPDATE public.wishs SET funding_mode = 'group_gift', pot_url = 'https://pot.example/w2' WHERE id = 997002$q$);
SELECT pg_temp.expect_ok('and goes back to bookings, pot cleared',
  $q$UPDATE public.wishs SET funding_mode = 'booking', pot_url = NULL WHERE id = 997002$q$);
SELECT pg_temp.expect_ok('a group gift without pledges changes its currency',
  $q$UPDATE public.wishs SET currency = 'USD' WHERE id = 997005$q$);
SELECT pg_temp.expect_ok('the price of a group gift with pledges goes down to 80, below the 90 pledged',
  $q$UPDATE public.wishs SET price = 80 WHERE id = 997001$q$);
RESET ROLE;
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a3');
SELECT pg_temp.expect_ok('B lowers their pledge below the new target',
  $q$UPDATE public.wish_contributions SET amount = 50 WHERE wish_id = 997001 AND user_id = '00000000-0000-4000-e000-0000000006a3'$q$);
SELECT pg_temp.expect_error('B raises it past the new target (30 + 51 > 80)',
  $q$UPDATE public.wish_contributions SET amount = 51 WHERE wish_id = 997001 AND user_id = '00000000-0000-4000-e000-0000000006a3'$q$,
  'group_gift_over_target');
RESET ROLE;

-- 9. Constraints of wishs.
SELECT pg_temp.expect_error('a group gift without price',
  $q$UPDATE public.wishs SET funding_mode = 'group_gift', price = NULL WHERE id = 997002$q$,
  'new row for relation "wishs" violates check constraint "wishs_group_gift_needs_price"');
SELECT pg_temp.expect_error('a group gift of quantity 2',
  $q$UPDATE public.wishs SET funding_mode = 'group_gift', quantity = 2 WHERE id = 997002$q$,
  'new row for relation "wishs" violates check constraint "wishs_group_gift_single_quantity"');
SELECT pg_temp.expect_error('a group gift of price NaN (no cap)',
  $q$UPDATE public.wishs SET price = 'NaN' WHERE id = 997001$q$,
  'new row for relation "wishs" violates check constraint "wishs_group_gift_needs_price"');
SELECT pg_temp.expect_error('a group gift of infinite price',
  $q$UPDATE public.wishs SET price = 'Infinity' WHERE id = 997001$q$,
  'new row for relation "wishs" violates check constraint "wishs_group_gift_needs_price"');
SELECT pg_temp.expect_error('a group gift whose price rounds to 0',
  $q$UPDATE public.wishs SET price = 0.0004 WHERE id = 997001$q$,
  'new row for relation "wishs" violates check constraint "wishs_group_gift_needs_price"');
SELECT pg_temp.expect_error('a pot on a plain wish',
  $q$UPDATE public.wishs SET pot_url = 'https://pot.example/w2' WHERE id = 997002$q$,
  'new row for relation "wishs" violates check constraint "wishs_pot_url_only_group_gift"');
SELECT pg_temp.expect_error('a pot link too long',
  $q$UPDATE public.wishs SET pot_url = 'https://pot.example/' || repeat('x', 2048) WHERE id = 997001$q$,
  'new row for relation "wishs" violates check constraint "wishs_pot_url_max_length"');
SELECT pg_temp.expect_value('a wish inserted without the column takes bookings (store versions)',
  $q$WITH w AS (
       INSERT INTO public.wishs (name, description, quantity, wishlist_id, updated_by)
       VALUES ('W8 plain', '', 1, 996001, '00000000-0000-4000-e000-0000000006a1')
       RETURNING funding_mode)
     SELECT funding_mode::text FROM w$q$, 'booking');

-- 10. A received group gift is settled.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a2');
SELECT pg_temp.expect_ok('A pledges 20 on W5',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997005, '00000000-0000-4000-e000-0000000006a2', 20, 'USD')$q$);
RESET ROLE;
INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity) VALUES
  ('00000000-0000-4000-e000-0000000006a1', 997005, 996001, 1);
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a2');
SELECT pg_temp.expect_error('A changes their pledge on a received wish',
  $q$UPDATE public.wish_contributions SET amount = 10 WHERE wish_id = 997005 AND user_id = '00000000-0000-4000-e000-0000000006a2'$q$,
  'group_gift_received');
SELECT pg_temp.expect_error('A withdraws it',
  $q$DELETE FROM public.wish_contributions WHERE wish_id = 997005 AND user_id = '00000000-0000-4000-e000-0000000006a2'$q$,
  'group_gift_received');
SELECT pg_temp.expect_value('A reads that the owner received the wish',
  $q$SELECT public.can_read_completed_wish(997005)::text$q$, 'true');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a3');
SELECT pg_temp.expect_error('B pledges on a received wish',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997005, '00000000-0000-4000-e000-0000000006a3', 5, 'USD')$q$,
  'group_gift_received');
RESET ROLE;

-- 11. A pledger keeps the wish when the list turns private, and withdraws.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a2');
SELECT pg_temp.expect_ok('A pledges 10 on W7',
  $q$INSERT INTO public.wish_contributions (wish_id, user_id, amount, currency) VALUES (997007, '00000000-0000-4000-e000-0000000006a2', 10, 'EUR')$q$);
RESET ROLE;
UPDATE public.wishlists SET visibility = 'private' WHERE id = 996004;
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a2');
SELECT pg_temp.expect_value('A still reads W7',
  $q$SELECT count(*) FROM public.wishs WHERE id = 997007$q$, '1');
SELECT pg_temp.expect_value('and their own amount, not the total',
  $q$SELECT format('%s|%s', coalesce(contributed::text, 'hidden'), my_amount)
     FROM public.get_group_gift_progress(ARRAY[997007]::bigint[])$q$, 'hidden|10.000');
SELECT pg_temp.expect_denied('A cannot raise it on a private list',
  $q$UPDATE public.wish_contributions SET amount = 15 WHERE wish_id = 997007 AND user_id = '00000000-0000-4000-e000-0000000006a2'$q$);
SELECT pg_temp.expect_denied('nor lower it: only withdrawing is left',
  $q$UPDATE public.wish_contributions SET amount = 5 WHERE wish_id = 997007 AND user_id = '00000000-0000-4000-e000-0000000006a2'$q$);
SELECT pg_temp.expect_ok('A withdraws it',
  $q$DELETE FROM public.wish_contributions WHERE wish_id = 997007 AND user_id = '00000000-0000-4000-e000-0000000006a2'$q$);
SELECT pg_temp.expect_value('and no longer reads W7',
  $q$SELECT count(*) FROM public.wishs WHERE id = 997007$q$, '0');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a3');
SELECT pg_temp.expect_value('B cannot withdraw the pledge of A',
  $q$WITH d AS (DELETE FROM public.wish_contributions WHERE wish_id = 997001 AND user_id = '00000000-0000-4000-e000-0000000006a2' RETURNING id)
     SELECT count(*) FROM d$q$, '0');
RESET ROLE;

-- 12. A removed group gift alerts its pledgers, without push. W1 has the
-- pledges of A (30) and B (50); W5 (received) the pledge of A.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a1');
SELECT pg_temp.expect_ok('the owner removes W1 and W5',
  $q$DELETE FROM public.wishs WHERE id IN (997001, 997005)$q$);
RESET ROLE;
SELECT pg_temp.expect_value('one contribution alert per pledger of W1',
  $q$SELECT string_agg(p.pseudo || ':' || r.kind || ':' || r.quantity, ',' ORDER BY p.pseudo)
     FROM public.booked_wish_removals r JOIN public.profiles p ON p.id = r.booker_id
     WHERE r.wish_id = 997001$q$, 'gg_a:contribution:1,gg_b:contribution:1');
SELECT pg_temp.expect_value('none for the received W5',
  $q$SELECT count(*) FROM public.booked_wish_removals WHERE wish_id = 997005$q$, '0');
SELECT pg_temp.expect_value('no push for a pledge',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_removed'
       AND recipient_id IN ('00000000-0000-4000-e000-0000000006a2', '00000000-0000-4000-e000-0000000006a3')$q$, '0');
SELECT pg_temp.expect_value('the pledges went with the wishes',
  $q$SELECT count(*) FROM public.wish_contributions WHERE wish_id IN (997001, 997005)$q$, '0');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000006a1');
SELECT pg_temp.expect_ok('the owner removes W6, booked by A',
  $q$DELETE FROM public.wishs WHERE id = 997006$q$);
RESET ROLE;
SELECT pg_temp.expect_value('a removed booking is still a booking alert',
  $q$SELECT string_agg(kind, ',') FROM public.booked_wish_removals WHERE wish_id = 997006$q$, 'booking');
SELECT pg_temp.expect_value('with its push',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'booked_wish_removed' AND recipient_id = '00000000-0000-4000-e000-0000000006a2'$q$, '1');

ROLLBACK;
