-- Rules of device_tokens (20261208100000_device_tokens).
--
-- One FCM token per device, written only through register_device_token and
-- unregister_device_token. Who may call them, what they write, and what a
-- change of account on the same phone does to the token.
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

-- Fixtures. A and B are two accounts of the same phone.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-e000-0000000000d1'),
  ('00000000-0000-4000-e000-0000000000d2');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e000-0000000000d1', 'dt_a'),
  ('00000000-0000-4000-e000-0000000000d2', 'dt_b');

-- 1. register inserts the token for the caller.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d1');
SELECT public.register_device_token('tok1', 'ios', 'fr');
RESET ROLE;
SELECT pg_temp.expect_value('register: inserts the token for auth.uid()',
  $q$SELECT user_id || ',' || platform || ',' || locale FROM public.device_tokens WHERE token = 'tok1'$q$,
  '00000000-0000-4000-e000-0000000000d1,ios,fr');

-- 2. Same token, same user: locale and updated_at move.
UPDATE public.device_tokens SET updated_at = now() - interval '1 day' WHERE token = 'tok1';
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d1');
SELECT public.register_device_token('tok1', 'ios', 'en');
RESET ROLE;
SELECT pg_temp.expect_value('register: same token, same user updates the locale',
  $q$SELECT locale FROM public.device_tokens WHERE token = 'tok1'$q$, 'en');
SELECT pg_temp.expect_value('register: same token, same user updates updated_at',
  $q$SELECT (updated_at > now() - interval '1 hour')::text FROM public.device_tokens WHERE token = 'tok1'$q$,
  'true');
SELECT pg_temp.expect_value('register: same token, same user keeps one row',
  $q$SELECT count(*)::text FROM public.device_tokens WHERE token = 'tok1'$q$, '1');

-- 3. The token of A moves to B (B signs in on the phone of A).
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d2');
SELECT public.register_device_token('tok1', 'android', 'hy');
RESET ROLE;
SELECT pg_temp.expect_value('register: token of A moves to B, one row',
  $q$SELECT count(*)::text FROM public.device_tokens WHERE token = 'tok1'$q$, '1');
SELECT pg_temp.expect_value('register: token of A moves to B, owner is B',
  $q$SELECT user_id || ',' || platform || ',' || locale FROM public.device_tokens WHERE token = 'tok1'$q$,
  '00000000-0000-4000-e000-0000000000d2,android,hy');

-- 4. unregister.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d1');
SELECT public.register_device_token('tok2', 'ios', 'fr');
SELECT public.register_device_token('tok3', 'ios', 'fr');
SELECT public.unregister_device_token('tok3');
RESET ROLE;
SELECT pg_temp.expect_value('unregister: deletes own token',
  $q$SELECT count(*)::text FROM public.device_tokens WHERE token = 'tok3'$q$, '0');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d2');
SELECT public.unregister_device_token('tok2');
RESET ROLE;
SELECT pg_temp.expect_value('unregister: ignores the token of another user',
  $q$SELECT count(*)::text FROM public.device_tokens WHERE token = 'tok2'$q$, '1');

-- 5. Validation.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d1');
SELECT pg_temp.expect_state('register: rejects an unknown platform',
  $q$SELECT public.register_device_token('tok4', 'web', 'fr')$q$, '23514');
SELECT pg_temp.expect_state('register: rejects an unknown locale',
  $q$SELECT public.register_device_token('tok4', 'ios', 'de')$q$, '23514');
SELECT pg_temp.expect_state('register: rejects an empty token',
  $q$SELECT public.register_device_token('', 'ios', 'fr')$q$, '23514');
RESET ROLE;

-- 5b. Length of a token, number of tokens per account, account without profile.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d1');
SELECT pg_temp.expect_state('register: rejects a token over 512 characters',
  $q$SELECT public.register_device_token(repeat('x', 513), 'ios', 'fr')$q$, '23514');
SELECT public.register_device_token(repeat('x', 512), 'ios', 'fr');
RESET ROLE;
SELECT pg_temp.expect_value('register: a token of 512 characters is accepted',
  $q$SELECT count(*)::text FROM public.device_tokens WHERE char_length(token) = 512$q$, '1');

INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-e000-0000000000d3'), ('00000000-0000-4000-e000-0000000000d4');
INSERT INTO public.profiles (id, pseudo) VALUES ('00000000-0000-4000-e000-0000000000d3', 'dt_c');
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d3');
SELECT public.register_device_token('cap-' || i, 'ios', 'fr') FROM generate_series(1, 10) AS i;
RESET ROLE;
-- cap-1 is the oldest, cap-10 the newest.
UPDATE public.device_tokens SET updated_at = now() - (11 - split_part(token, '-', 2)::int) * interval '1 hour'
WHERE token LIKE 'cap-%';
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d3');
SELECT public.register_device_token('cap-11', 'ios', 'fr');
RESET ROLE;
SELECT pg_temp.expect_value('register: at most 10 tokens per account, the oldest goes',
  $q$SELECT count(*)::text || ' ' || bool_and(token <> 'cap-1')::text || ' ' || bool_or(token = 'cap-11')::text
     FROM public.device_tokens WHERE user_id = '00000000-0000-4000-e000-0000000000d3'$q$, '10 true true');
-- Registering again an existing token does not drop anything.
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d3');
SELECT public.register_device_token('cap-5', 'ios', 'en');
RESET ROLE;
SELECT pg_temp.expect_value('register: an existing token refreshes without dropping another',
  $q$SELECT count(*)::text FROM public.device_tokens WHERE user_id = '00000000-0000-4000-e000-0000000000d3'$q$, '10');
-- The token being registered is never the one dropped, even when every other
-- token ties with it on updated_at and was created later.
UPDATE public.device_tokens SET updated_at = now(), created_at = now() + interval '1 day'
WHERE user_id = '00000000-0000-4000-e000-0000000000d3';
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d3');
SELECT public.register_device_token('cap-12', 'ios', 'fr');
RESET ROLE;
SELECT pg_temp.expect_value('register: the new token survives a tie on every timestamp',
  $q$SELECT count(*)::text || ' ' || bool_or(token = 'cap-12')::text
     FROM public.device_tokens WHERE user_id = '00000000-0000-4000-e000-0000000000d3'$q$, '10 true');

SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d4');
SELECT pg_temp.expect_error('register: no profile raises a named error',
  $q$SELECT public.register_device_token('nop', 'ios', 'fr')$q$, 'profile_required');
RESET ROLE;

-- 6. Access.
SELECT pg_temp.act_as_anon();
SELECT pg_temp.expect_denied('anon cannot execute register',
  $q$SELECT public.register_device_token('tok5', 'ios', 'fr')$q$);
SELECT pg_temp.expect_denied('anon cannot execute unregister',
  $q$SELECT public.unregister_device_token('tok1')$q$);
SELECT pg_temp.act_as('00000000-0000-4000-e000-0000000000d1');
SELECT pg_temp.expect_denied('authenticated cannot SELECT device_tokens',
  $q$SELECT count(*) FROM public.device_tokens$q$);
SELECT pg_temp.expect_denied('authenticated cannot INSERT into device_tokens',
  $q$INSERT INTO public.device_tokens (token, user_id, platform, locale)
     VALUES ('tok6', '00000000-0000-4000-e000-0000000000d1', 'ios', 'fr')$q$);
SELECT pg_temp.expect_denied('authenticated cannot DELETE from device_tokens',
  $q$DELETE FROM public.device_tokens$q$);
RESET ROLE;

-- 7. Account deletion removes the tokens.
DELETE FROM public.profiles WHERE id = '00000000-0000-4000-e000-0000000000d1';
SELECT pg_temp.expect_value('account deletion removes the tokens',
  $q$SELECT count(*)::text FROM public.device_tokens WHERE user_id = '00000000-0000-4000-e000-0000000000d1'$q$,
  '0');
SELECT pg_temp.expect_value('account deletion keeps the tokens of others',
  $q$SELECT count(*)::text FROM public.device_tokens WHERE user_id = '00000000-0000-4000-e000-0000000000d2'$q$, '1');

ROLLBACK;
