-- Currency columns of wishs and profiles (20261129100000_add_currency_columns).
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

-- Functions created by postgres have no EXECUTE for PUBLIC by default
-- (20261012110000_restrict_anon_privileges): the helpers below are called
-- after switching role. Rolled back with the rest.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

CREATE FUNCTION pg_temp.expect_denied(label text, statement text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE EXCEPTION 'FAIL %: allowed, expected a denial', label;
EXCEPTION WHEN insufficient_privilege OR check_violation THEN
  RAISE NOTICE 'ok   % (denied)', label;
END $$;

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

CREATE FUNCTION pg_temp.expect_true(label text, condition boolean)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF condition IS NOT TRUE THEN
    RAISE EXCEPTION 'FAIL %', label;
  END IF;
  RAISE NOTICE 'ok   %', label;
END $$;

CREATE FUNCTION pg_temp.act_as(user_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', user_id::text, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
END $$;

-- Fixtures: two users, one wishlist.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-e100-00000000000a'),
  ('00000000-0000-4000-e100-00000000000b');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e100-00000000000a', 'cur_a'),
  ('00000000-0000-4000-e100-00000000000b', 'cur_b');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by) VALUES
  (920001, 'A list', '00000000-0000-4000-e100-00000000000a', '#FFFFFF', '00000000-0000-4000-e100-00000000000a');

-- wishs.currency
INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by) VALUES
  (930001, 'no currency', '', 920001, '00000000-0000-4000-e100-00000000000a');
SELECT pg_temp.expect_true('wish without currency defaults to EUR',
  (SELECT currency = 'EUR' FROM public.wishs WHERE id = 930001));

SELECT pg_temp.expect_denied('lowercase currency',
  $q$INSERT INTO public.wishs (name, description, wishlist_id, updated_by, currency) VALUES ('x', '', 920001, '00000000-0000-4000-e100-00000000000a', 'usd')$q$);
SELECT pg_temp.expect_denied('four-letter currency',
  $q$INSERT INTO public.wishs (name, description, wishlist_id, updated_by, currency) VALUES ('x', '', 920001, '00000000-0000-4000-e100-00000000000a', 'EURO')$q$);
SELECT pg_temp.expect_rows('valid currency accepted',
  $q$INSERT INTO public.wishs (name, description, wishlist_id, updated_by, currency) VALUES ('x', '', 920001, '00000000-0000-4000-e100-00000000000a', 'USD')$q$, 1);

-- profiles.currency
SELECT pg_temp.expect_true('profile currency is NULL by default',
  (SELECT currency IS NULL FROM public.profiles WHERE id = '00000000-0000-4000-e100-00000000000a'));
SELECT pg_temp.expect_denied('profile lowercase currency',
  $q$UPDATE public.profiles SET currency = 'usd' WHERE id = '00000000-0000-4000-e100-00000000000a'$q$);

SELECT pg_temp.act_as('00000000-0000-4000-e100-00000000000a');
SELECT pg_temp.expect_rows('own profile currency updated',
  $q$UPDATE public.profiles SET currency = 'USD' WHERE id = '00000000-0000-4000-e100-00000000000a'$q$, 1);
SELECT pg_temp.expect_rows('profile currency of another user not updated',
  $q$UPDATE public.profiles SET currency = 'USD' WHERE id = '00000000-0000-4000-e100-00000000000b'$q$, 0);
RESET ROLE;
SELECT pg_temp.expect_true('currencies stored as expected',
  (SELECT (SELECT currency FROM public.profiles WHERE id = '00000000-0000-4000-e100-00000000000a') = 'USD'
      AND (SELECT currency FROM public.profiles WHERE id = '00000000-0000-4000-e100-00000000000b') IS NULL));

ROLLBACK;
