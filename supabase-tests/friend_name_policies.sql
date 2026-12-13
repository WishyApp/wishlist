-- Rules of profile_friend_names (20261213100000_profile_friend_names).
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
EXCEPTION WHEN insufficient_privilege OR check_violation OR not_null_violation THEN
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

-- Fixtures. A owns a friend name.
-- B is an accepted friend of A (B asked), C an accepted friend of A (A asked),
-- D asked A and is pending, E received a request from A and is pending, F is
-- a stranger, G sent a request to A that A rejected, A blocked H.
-- F has a public wishlist, so that A and the others can read F's profile
-- without being friends: the friend name must not follow that profile rule.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-f000-00000000000a'),
  ('00000000-0000-4000-f000-00000000000b'),
  ('00000000-0000-4000-f000-00000000000c'),
  ('00000000-0000-4000-f000-00000000000d'),
  ('00000000-0000-4000-f000-00000000000e'),
  ('00000000-0000-4000-f000-00000000000f'),
  ('00000000-0000-4000-f000-000000000010'),
  ('00000000-0000-4000-f000-000000000011');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-f000-00000000000a', 'fname_a'),
  ('00000000-0000-4000-f000-00000000000b', 'fname_b'),
  ('00000000-0000-4000-f000-00000000000c', 'fname_c'),
  ('00000000-0000-4000-f000-00000000000d', 'fname_d'),
  ('00000000-0000-4000-f000-00000000000e', 'fname_e'),
  ('00000000-0000-4000-f000-00000000000f', 'fname_f'),
  ('00000000-0000-4000-f000-000000000010', 'fname_g'),
  ('00000000-0000-4000-f000-000000000011', 'fname_h');
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (931001, '00000000-0000-4000-f000-00000000000b', '00000000-0000-4000-f000-00000000000a', 'accepted'),
  (931002, '00000000-0000-4000-f000-00000000000a', '00000000-0000-4000-f000-00000000000c', 'accepted'),
  (931003, '00000000-0000-4000-f000-00000000000d', '00000000-0000-4000-f000-00000000000a', 'pending'),
  (931004, '00000000-0000-4000-f000-00000000000a', '00000000-0000-4000-f000-00000000000e', 'pending'),
  (931005, '00000000-0000-4000-f000-000000000010', '00000000-0000-4000-f000-00000000000a', 'rejected'),
  (931006, '00000000-0000-4000-f000-00000000000a', '00000000-0000-4000-f000-000000000011', 'blocked');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (931101, 'public list of F', '00000000-0000-4000-f000-00000000000f', '#FFFFFF', '00000000-0000-4000-f000-00000000000f', 'public');

-- As A, the owner
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000a');
SELECT pg_temp.expect_rows('owner inserts own friend name',
  $q$INSERT INTO public.profile_friend_names (profile_id, name) VALUES ('00000000-0000-4000-f000-00000000000a', 'Alice Martin')$q$, 1);
SELECT pg_temp.expect_rows('owner reads own friend name',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
SELECT pg_temp.expect_rows('owner updates own friend name',
  $q$UPDATE public.profile_friend_names SET name = 'Alice M.' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
SELECT pg_temp.expect_denied('owner hands the row to someone else',
  $q$UPDATE public.profile_friend_names SET profile_id = '00000000-0000-4000-f000-00000000000f' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('owner inserts a friend name for someone else',
  $q$INSERT INTO public.profile_friend_names (profile_id, name) VALUES ('00000000-0000-4000-f000-00000000000f', 'Not me')$q$);

-- Name checks: 1 to 50 characters, trimmed, no control character
SELECT pg_temp.expect_rows('50 characters accepted',
  $q$UPDATE public.profile_friend_names SET name = repeat('é', 50) WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
SELECT pg_temp.expect_denied('51 characters rejected',
  $q$UPDATE public.profile_friend_names SET name = repeat('é', 51) WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('empty name rejected',
  $q$UPDATE public.profile_friend_names SET name = '' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('blank name rejected',
  $q$UPDATE public.profile_friend_names SET name = '   ' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('leading space rejected',
  $q$UPDATE public.profile_friend_names SET name = ' Alice' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('trailing space rejected',
  $q$UPDATE public.profile_friend_names SET name = 'Alice ' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('line break rejected',
  $q$UPDATE public.profile_friend_names SET name = E'Alice\nMartin' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('tab rejected',
  $q$UPDATE public.profile_friend_names SET name = E'Alice\tMartin' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('line separator rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\2028Martin' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('paragraph separator rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\2029Martin' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('bidi override rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\202EMartin' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('bidi embedding rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\202AMartin' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('bidi isolate rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\2067Martin' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('zero width space alone rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'\200B' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('Hangul filler alone rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'\3164' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('word joiner rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Ali\2060ce' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('BOM rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\FEFF' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('right-to-left mark rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\200F' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('arabic letter mark rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\061C' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('leading no-break space rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'\00A0Alice' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('trailing ideographic space rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\3000' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_denied('only no-break spaces rejected',
  $q$UPDATE public.profile_friend_names SET name = U&'\00A0\00A0' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_rows('inner no-break space accepted',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice\00A0Martin' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
SELECT pg_temp.expect_rows('emoji sequence with a zero width joiner accepted',
  $q$UPDATE public.profile_friend_names SET name = U&'Alice \+01F468\200D\+01F469\200D\+01F467' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
SELECT pg_temp.expect_denied('NULL name rejected',
  $q$UPDATE public.profile_friend_names SET name = NULL WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$);
SELECT pg_temp.expect_rows('inner spaces and emoji accepted',
  $q$UPDATE public.profile_friend_names SET name = 'Alice Martin 🎁' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
-- The same name as someone else's, or as a pseudo, is allowed: not unique
SELECT pg_temp.expect_rows('owner takes a name equal to a pseudo',
  $q$UPDATE public.profile_friend_names SET name = 'fname_b' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
SELECT pg_temp.expect_rows('owner back to a regular name',
  $q$UPDATE public.profile_friend_names SET name = 'Alice Martin' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);

-- As B and C, accepted friends (B sent the request, A sent it to C)
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000b');
SELECT pg_temp.expect_rows('friend who sent the request reads the name',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a' AND name = 'Alice Martin'$q$, 1);
SELECT pg_temp.expect_rows('friend updates the name of another',
  $q$UPDATE public.profile_friend_names SET name = 'Hacked' WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 0);
SELECT pg_temp.expect_rows('friend deletes the name of another',
  $q$DELETE FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 0);
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000c');
SELECT pg_temp.expect_rows('friend who received the request reads the name',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);

-- As D (pending requester), E (pending receiver) and F (stranger): they can
-- read A's profile (pending friendship, or A reads F's public list), not the
-- friend name
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000d');
SELECT pg_temp.expect_rows('pending requester reads the profile',
  $q$SELECT * FROM public.profiles WHERE id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
SELECT pg_temp.expect_rows('pending requester reads no friend name',
  $q$SELECT * FROM public.profile_friend_names$q$, 0);
SELECT pg_temp.expect_rows('pending requester updates nothing',
  $q$UPDATE public.profile_friend_names SET name = 'Hacked'$q$, 0);
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000e');
SELECT pg_temp.expect_rows('pending receiver reads no friend name',
  $q$SELECT * FROM public.profile_friend_names$q$, 0);
SELECT pg_temp.expect_rows('pending receiver deletes nothing',
  $q$DELETE FROM public.profile_friend_names$q$, 0);
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000f');
SELECT pg_temp.expect_rows('stranger reads no friend name',
  $q$SELECT * FROM public.profile_friend_names$q$, 0);
SELECT pg_temp.expect_rows('stranger deletes nothing',
  $q$DELETE FROM public.profile_friend_names$q$, 0);
-- F gives a friend name too: A reads F's profile through the public list,
-- not F's friend name
SELECT pg_temp.expect_rows('stranger inserts own friend name',
  $q$INSERT INTO public.profile_friend_names (profile_id, name) VALUES ('00000000-0000-4000-f000-00000000000f', 'Fanny')$q$, 1);
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000a');
SELECT pg_temp.expect_rows('reader of a public list reads the owner profile',
  $q$SELECT * FROM public.profiles WHERE id = '00000000-0000-4000-f000-00000000000f'$q$, 1);
SELECT pg_temp.expect_rows('reader of a public list reads no friend name',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000f'$q$, 0);

-- Without any friendship the check is false, not NULL: a NOT around it must
-- never grant anything
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000f');
DO $$
BEGIN
  IF public.can_read_friend_name('00000000-0000-4000-f000-00000000000a') IS NOT FALSE THEN
    RAISE EXCEPTION 'FAIL can_read_friend_name for a stranger is not false';
  END IF;
  IF public.can_read_friend_name('00000000-0000-4000-f000-00000000000f') IS NOT TRUE THEN
    RAISE EXCEPTION 'FAIL can_read_friend_name of oneself is not true';
  END IF;
  RAISE NOTICE 'ok   can_read_friend_name is false for a stranger, true for oneself';
END $$;
RESET ROLE;
-- Without a reader (no JWT: service_role, cron) too
DO $$
BEGIN
  IF public.can_user_read_friend_name(NULL, '00000000-0000-4000-f000-00000000000a') IS NOT FALSE THEN
    RAISE EXCEPTION 'FAIL can_user_read_friend_name without a reader is not false';
  END IF;
  IF public.can_user_read_friend_name(NULL, NULL) IS NOT FALSE THEN
    RAISE EXCEPTION 'FAIL can_user_read_friend_name without anyone is not false';
  END IF;
  RAISE NOTICE 'ok   can_user_read_friend_name is false without a reader';
END $$;

-- Rejected and blocked friendships give no access
SELECT pg_temp.act_as('00000000-0000-4000-f000-000000000010');
SELECT pg_temp.expect_rows('rejected requester reads nothing',
  $q$SELECT * FROM public.profile_friend_names$q$, 0);
SELECT pg_temp.act_as('00000000-0000-4000-f000-000000000011');
SELECT pg_temp.expect_rows('blocked user reads nothing',
  $q$SELECT * FROM public.profile_friend_names$q$, 0);

-- Nobody writes the row of another user: friends, pending users, strangers
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000b');
SELECT pg_temp.expect_denied('friend inserts a row for the owner',
  $q$INSERT INTO public.profile_friend_names (profile_id, name) VALUES ('00000000-0000-4000-f000-00000000000a', 'Hacked')$q$);
SELECT pg_temp.expect_denied('friend upserts the row of the owner',
  $q$INSERT INTO public.profile_friend_names (profile_id, name) VALUES ('00000000-0000-4000-f000-00000000000a', 'Hacked') ON CONFLICT (profile_id) DO UPDATE SET name = 'Hacked'$q$);
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000d');
SELECT pg_temp.expect_denied('pending requester upserts the row of the owner',
  $q$INSERT INTO public.profile_friend_names (profile_id, name) VALUES ('00000000-0000-4000-f000-00000000000a', 'Hacked') ON CONFLICT (profile_id) DO UPDATE SET name = 'Hacked'$q$);
RESET ROLE;
SELECT pg_temp.expect_rows('row of the owner untouched',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a' AND name = 'Alice Martin'$q$, 1);

-- The upsert and the removal of the app, as the owner, on a user without a
-- row first
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000c');
SELECT pg_temp.expect_rows('owner upsert creates the row',
  $q$INSERT INTO public.profile_friend_names (profile_id, name) VALUES ('00000000-0000-4000-f000-00000000000c', 'Camille') ON CONFLICT (profile_id) DO UPDATE SET name = EXCLUDED.name$q$, 1);
SELECT pg_temp.expect_rows('owner upsert updates the row',
  $q$INSERT INTO public.profile_friend_names (profile_id, name) VALUES ('00000000-0000-4000-f000-00000000000c', 'Camille D.') ON CONFLICT (profile_id) DO UPDATE SET name = EXCLUDED.name$q$, 1);
SELECT pg_temp.expect_rows('owner reads the upserted row',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000c' AND name = 'Camille D.'$q$, 1);
SELECT pg_temp.expect_rows('owner removes own friend name',
  $q$DELETE FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000c'$q$, 1);

-- Access follows the friendship: it goes away with it
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000b');
SELECT pg_temp.expect_rows('friend still reads the name',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
RESET ROLE;
UPDATE public.friendships SET status = 'rejected' WHERE id = 931001;
DELETE FROM public.friendships WHERE id = 931002;
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000b');
SELECT pg_temp.expect_rows('friendship moved off accepted removes access',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 0);
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000c');
SELECT pg_temp.expect_rows('deleted friendship removes access',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 0);
RESET ROLE;

-- The row goes with the profile (account deletion)
DELETE FROM public.profiles WHERE id = '00000000-0000-4000-f000-00000000000f';
SELECT pg_temp.expect_rows('friend name deleted with the profile',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000f'$q$, 0);

-- Function attributes: the policy helper is SECURITY DEFINER, both are
-- STABLE with a pinned search_path, and the pair rule is not executable by
-- clients (it tells the friendship status of any pair).
DO $$
DECLARE
  f pg_proc%ROWTYPE;
BEGIN
  SELECT * INTO f FROM pg_proc WHERE oid = 'public.can_read_friend_name(uuid)'::regprocedure;
  IF NOT f.prosecdef THEN
    RAISE EXCEPTION 'FAIL can_read_friend_name is not SECURITY DEFINER';
  END IF;
  IF f.provolatile <> 's' THEN
    RAISE EXCEPTION 'FAIL can_read_friend_name is not STABLE';
  END IF;
  IF f.proconfig IS NULL OR NOT ('search_path=""' = ANY (f.proconfig)) THEN
    RAISE EXCEPTION 'FAIL can_read_friend_name does not pin search_path to empty (%)', f.proconfig;
  END IF;

  SELECT * INTO f FROM pg_proc WHERE oid = 'public.can_user_read_friend_name(uuid, uuid)'::regprocedure;
  IF f.prosecdef THEN
    RAISE EXCEPTION 'FAIL can_user_read_friend_name is SECURITY DEFINER';
  END IF;
  IF f.provolatile <> 's' THEN
    RAISE EXCEPTION 'FAIL can_user_read_friend_name is not STABLE';
  END IF;
  IF f.proconfig IS NULL OR NOT ('search_path=""' = ANY (f.proconfig)) THEN
    RAISE EXCEPTION 'FAIL can_user_read_friend_name does not pin search_path to empty (%)', f.proconfig;
  END IF;
  IF has_function_privilege('anon', f.oid, 'EXECUTE')
     OR has_function_privilege('authenticated', f.oid, 'EXECUTE') THEN
    RAISE EXCEPTION 'FAIL can_user_read_friend_name is executable by anon or authenticated';
  END IF;
  RAISE NOTICE 'ok   friend name helpers attributes and privileges';
END $$;

-- As anon
SELECT pg_temp.act_as_anon();
SELECT pg_temp.expect_denied('anon reads friend names', $q$SELECT * FROM public.profile_friend_names$q$);
SELECT pg_temp.expect_denied('anon inserts a friend name',
  $q$INSERT INTO public.profile_friend_names (profile_id, name) VALUES ('00000000-0000-4000-f000-00000000000e', 'Anon')$q$);
SELECT pg_temp.expect_denied('anon updates friend names', $q$UPDATE public.profile_friend_names SET name = 'Anon'$q$);
SELECT pg_temp.expect_denied('anon deletes friend names', $q$DELETE FROM public.profile_friend_names$q$);
SELECT pg_temp.expect_denied('anon executes can_read_friend_name',
  $q$SELECT public.can_read_friend_name('00000000-0000-4000-f000-00000000000a')$q$);

-- As a signed-in user: the pair rule tells nothing about other pairs
SELECT pg_temp.act_as('00000000-0000-4000-f000-00000000000a');
SELECT pg_temp.expect_denied('authenticated executes can_user_read_friend_name',
  $q$SELECT public.can_user_read_friend_name('00000000-0000-4000-f000-00000000000b', '00000000-0000-4000-f000-00000000000d')$q$);
RESET ROLE;

-- An accepted collaborator who is no longer a friend: can_read_profile still
-- opens A's profile to X through the shared wishlist, the friend name stays
-- closed. Locks the rule if this policy is ever aligned on can_read_profile.
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-f000-000000000012');
INSERT INTO public.profiles (id, pseudo) VALUES ('00000000-0000-4000-f000-000000000012', 'fname_x');
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (931009, '00000000-0000-4000-f000-00000000000a', '00000000-0000-4000-f000-000000000012', 'accepted');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (931102, 'private list of A shared with X', '00000000-0000-4000-f000-00000000000a', '#FFFFFF', '00000000-0000-4000-f000-00000000000a', 'private');
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, invited_by, responded_at) VALUES
  (931102, '00000000-0000-4000-f000-000000000012', 'accepted', '00000000-0000-4000-f000-00000000000a', now());
SELECT pg_temp.act_as('00000000-0000-4000-f000-000000000012');
SELECT pg_temp.expect_rows('collaborator friend reads the name',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
RESET ROLE;
DELETE FROM public.friendships WHERE id = 931009;
SELECT pg_temp.expect_rows('collaborator stays after the friendship',
  $q$SELECT * FROM public.wishlist_collaborators WHERE wishlist_id = 931102 AND status = 'accepted'$q$, 1);
SELECT pg_temp.act_as('00000000-0000-4000-f000-000000000012');
SELECT pg_temp.expect_rows('collaborator no longer friend reads the owner profile',
  $q$SELECT * FROM public.profiles WHERE id = '00000000-0000-4000-f000-00000000000a'$q$, 1);
SELECT pg_temp.expect_rows('collaborator no longer friend reads no friend name',
  $q$SELECT * FROM public.profile_friend_names WHERE profile_id = '00000000-0000-4000-f000-00000000000a'$q$, 0);
RESET ROLE;

ROLLBACK;
