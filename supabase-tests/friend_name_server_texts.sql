-- Friend names in the texts built by the database
-- (20261213110000_friend_names_in_server_texts): name_seen_by, the data
-- returned by claim_notifications, and most_gifted_friend of the year recap.
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

-- Functions created by postgres have no EXECUTE for PUBLIC by default
-- (20261012110000_restrict_anon_privileges): the helpers below are called
-- after switching role. Rolled back with the rest.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

CREATE FUNCTION pg_temp.expect_eq(label text, actual text, expected text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF actual IS DISTINCT FROM expected THEN
    RAISE EXCEPTION 'FAIL %: %, expected %', label, coalesce(actual, 'NULL'), coalesce(expected, 'NULL');
  END IF;
  RAISE NOTICE 'ok   % (%)', label, coalesce(actual, 'NULL');
END $$;

CREATE FUNCTION pg_temp.expect_denied(label text, statement text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE EXCEPTION 'FAIL %: allowed, expected a denial', label;
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'ok   % (denied)', label;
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

-- What send-push got from claim_notifications, filled as service_role.
CREATE TEMP TABLE claimed (id uuid, type public.notification_type, data jsonb, tokens jsonb, claimed_at timestamptz);
GRANT ALL ON claimed TO PUBLIC;

-- Fixtures.
--   A: has a friend name, a device, accepted friend of B (A asked), pending
--      with C (A asked)
--   B: has a friend name, accepted friend of A
--   C: no friend name, a device, received A's request
--   D: has a friend name, stranger to everyone
--   E: no friend name, accepted friend of A (A asked)
--   F: has a friend name, accepted friend of A until the claim (F asked)
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-f100-00000000000a'), ('00000000-0000-4000-f100-00000000000b'),
  ('00000000-0000-4000-f100-00000000000c'), ('00000000-0000-4000-f100-00000000000d'),
  ('00000000-0000-4000-f100-00000000000e'), ('00000000-0000-4000-f100-00000000000f');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-f100-00000000000a', 'fst_a'), ('00000000-0000-4000-f100-00000000000b', 'fst_b'),
  ('00000000-0000-4000-f100-00000000000c', 'fst_c'), ('00000000-0000-4000-f100-00000000000d', 'fst_d'),
  ('00000000-0000-4000-f100-00000000000e', 'fst_e'), ('00000000-0000-4000-f100-00000000000f', 'fst_f');
INSERT INTO public.profile_friend_names (profile_id, name) VALUES
  ('00000000-0000-4000-f100-00000000000a', 'Alice Martin'),
  ('00000000-0000-4000-f100-00000000000b', 'Bob'),
  ('00000000-0000-4000-f100-00000000000d', 'Diane'),
  ('00000000-0000-4000-f100-00000000000f', 'Fanny');
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (941001, '00000000-0000-4000-f100-00000000000a', '00000000-0000-4000-f100-00000000000b', 'accepted'),
  (941002, '00000000-0000-4000-f100-00000000000a', '00000000-0000-4000-f100-00000000000c', 'pending'),
  (941003, '00000000-0000-4000-f100-00000000000a', '00000000-0000-4000-f100-00000000000e', 'accepted'),
  (941004, '00000000-0000-4000-f100-00000000000f', '00000000-0000-4000-f100-00000000000a', 'accepted');
INSERT INTO public.device_tokens (token, user_id, platform, locale) VALUES
  ('fst-a-1', '00000000-0000-4000-f100-00000000000a', 'android', 'fr'),
  ('fst-c-1', '00000000-0000-4000-f100-00000000000c', 'ios', 'fr');

-- 1. name_seen_by
DO $$
BEGIN
  PERFORM pg_temp.expect_eq('name_seen_by: oneself sees the own friend name',
    public.name_seen_by('00000000-0000-4000-f100-00000000000a', '00000000-0000-4000-f100-00000000000a'), 'Alice Martin');
  PERFORM pg_temp.expect_eq('name_seen_by: accepted friend sees the friend name',
    public.name_seen_by('00000000-0000-4000-f100-00000000000b', '00000000-0000-4000-f100-00000000000a'), 'Alice Martin');
  PERFORM pg_temp.expect_eq('name_seen_by: the other side of the friendship too',
    public.name_seen_by('00000000-0000-4000-f100-00000000000a', '00000000-0000-4000-f100-00000000000b'), 'Bob');
  PERFORM pg_temp.expect_eq('name_seen_by: pending receiver sees the pseudo',
    public.name_seen_by('00000000-0000-4000-f100-00000000000c', '00000000-0000-4000-f100-00000000000a'), 'fst_a');
  PERFORM pg_temp.expect_eq('name_seen_by: stranger sees the pseudo',
    public.name_seen_by('00000000-0000-4000-f100-00000000000a', '00000000-0000-4000-f100-00000000000d'), 'fst_d');
  PERFORM pg_temp.expect_eq('name_seen_by: accepted friend without a friend name shows the pseudo',
    public.name_seen_by('00000000-0000-4000-f100-00000000000a', '00000000-0000-4000-f100-00000000000e'), 'fst_e');
  PERFORM pg_temp.expect_eq('name_seen_by: pending user without a friend name shows the pseudo',
    public.name_seen_by('00000000-0000-4000-f100-00000000000a', '00000000-0000-4000-f100-00000000000c'), 'fst_c');
  PERFORM pg_temp.expect_eq('name_seen_by: unknown profile is NULL',
    public.name_seen_by('00000000-0000-4000-f100-00000000000a', '00000000-0000-4000-f100-0000000000ff'), NULL);
  PERFORM pg_temp.expect_eq('name_seen_by: NULL profile is NULL',
    public.name_seen_by('00000000-0000-4000-f100-00000000000a', NULL), NULL);
END $$;

-- 2. notification_data_for
DO $$
DECLARE
  d jsonb;
BEGIN
  -- Every <x>_pseudo next to an <x>_id, the other keys untouched
  d := public.notification_data_for('00000000-0000-4000-f100-00000000000b', jsonb_build_object(
    'actor_id', '00000000-0000-4000-f100-00000000000a', 'actor_pseudo', 'old_a',
    'owner_id', '00000000-0000-4000-f100-00000000000d', 'owner_pseudo', 'old_d',
    'wish_name', 'Lamp', 'wishlist_id', 12));
  PERFORM pg_temp.expect_eq('data: a friend gets the friend name', d ->> 'actor_pseudo', 'Alice Martin');
  PERFORM pg_temp.expect_eq('data: a stranger gets the current pseudo', d ->> 'owner_pseudo', 'fst_d');
  PERFORM pg_temp.expect_eq('data: other keys untouched',
    (d - 'actor_pseudo' - 'owner_pseudo')::text,
    jsonb_build_object('actor_id', '00000000-0000-4000-f100-00000000000a',
      'owner_id', '00000000-0000-4000-f100-00000000000d', 'wish_name', 'Lamp', 'wishlist_id', 12)::text);

  d := public.notification_data_for('00000000-0000-4000-f100-00000000000a', jsonb_build_object(
    'friend_id', '00000000-0000-4000-f100-00000000000b', 'friend_pseudo', 'fst_b',
    'booker_id', '00000000-0000-4000-f100-00000000000b', 'booker_pseudo', 'fst_b'));
  PERFORM pg_temp.expect_eq('data: friend_pseudo resolved', d ->> 'friend_pseudo', 'Bob');
  PERFORM pg_temp.expect_eq('data: booker_pseudo resolved', d ->> 'booker_pseudo', 'Bob');

  -- What cannot be resolved keeps its copied value
  d := public.notification_data_for('00000000-0000-4000-f100-00000000000b', jsonb_build_object(
    'actor_id', 'not-a-uuid', 'actor_pseudo', 'kept_1',
    'owner_pseudo', 'kept_2',
    'booker_id', '00000000-0000-4000-f100-0000000000ff', 'booker_pseudo', 'kept_3',
    'friend_id', 42, 'friend_pseudo', 'kept_4'));
  PERFORM pg_temp.expect_eq('data: malformed id keeps the value', d ->> 'actor_pseudo', 'kept_1');
  PERFORM pg_temp.expect_eq('data: missing id keeps the value', d ->> 'owner_pseudo', 'kept_2');
  PERFORM pg_temp.expect_eq('data: deleted profile keeps the value', d ->> 'booker_pseudo', 'kept_3');
  PERFORM pg_temp.expect_eq('data: number id keeps the value', d ->> 'friend_pseudo', 'kept_4');

  PERFORM pg_temp.expect_eq('data: empty object unchanged',
    public.notification_data_for('00000000-0000-4000-f100-00000000000b', '{}')::text, '{}');
  PERFORM pg_temp.expect_eq('data: an array is returned as it is',
    public.notification_data_for('00000000-0000-4000-f100-00000000000b', '[1, 2]')::text, '[1, 2]');
  PERFORM pg_temp.expect_eq('data: a key named _pseudo alone is left',
    public.notification_data_for('00000000-0000-4000-f100-00000000000b', '{"_pseudo": "x"}')::text, '{"_pseudo": "x"}');
END $$;

-- 3. The claim, as send-push does it. Only the rows of this file.
DELETE FROM public.notifications;
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data) VALUES
  -- B accepted A's request: A sees B's friend name
  ('00000000-0000-4000-f100-00000000000a', 'friend_accepted', '941001',
   jsonb_build_object('actor_id', '00000000-0000-4000-f100-00000000000b', 'actor_pseudo', 'fst_b')),
  -- C received A's request: still pending, C sees the pseudo
  ('00000000-0000-4000-f100-00000000000c', 'friend_request',
   '00000000-0000-4000-f100-00000000000a:' || public.paris_today()::text,
   jsonb_build_object('actor_id', '00000000-0000-4000-f100-00000000000a', 'actor_pseudo', 'fst_a')),
  -- F removed a wish A had booked, while still friends; the friendship is
  -- removed before the claim: A gets F's pseudo, not F's friend name
  ('00000000-0000-4000-f100-00000000000a', 'booked_wish_removed', 'fst-removed-1',
   jsonb_build_object('owner_id', '00000000-0000-4000-f100-00000000000f', 'owner_pseudo', 'fst_f', 'wish_name', 'Lamp'));
DELETE FROM public.friendships WHERE id = 941004;

SET LOCAL ROLE service_role;
INSERT INTO claimed SELECT * FROM public.claim_notifications(100);
RESET ROLE;

SELECT pg_temp.expect_eq('claim: every row claimed',
  (SELECT string_agg(c.type::text, ',' ORDER BY c.type::text) FROM claimed c), 'booked_wish_removed,friend_accepted,friend_request');
SELECT pg_temp.expect_eq('claim: a friendship removed before the claim gives the pseudo',
  (SELECT c.data ->> 'owner_pseudo' FROM claimed c WHERE c.type = 'booked_wish_removed'), 'fst_f');
SELECT pg_temp.expect_eq('claim: the friend gets the friend name',
  (SELECT c.data ->> 'actor_pseudo' FROM claimed c WHERE c.type = 'friend_accepted'), 'Bob');
SELECT pg_temp.expect_eq('claim: the pending receiver gets the pseudo',
  (SELECT c.data ->> 'actor_pseudo' FROM claimed c WHERE c.type = 'friend_request'), 'fst_a');
SELECT pg_temp.expect_eq('claim: the id is still there',
  (SELECT c.data ->> 'actor_id' FROM claimed c WHERE c.type = 'friend_accepted'), '00000000-0000-4000-f100-00000000000b');
SELECT pg_temp.expect_eq('claim: the stored data is unchanged',
  (SELECT n.data ->> 'actor_pseudo' FROM public.notifications n WHERE n.type = 'friend_accepted'), 'fst_b');

-- 4. Year recap: B offered two wishes to A (friends), one to D (stranger,
-- public list); C offered one to D only.
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (941101, 'list of A', '00000000-0000-4000-f100-00000000000a', '#FFFFFF', '00000000-0000-4000-f100-00000000000a', 'public'),
  (941102, 'list of D', '00000000-0000-4000-f100-00000000000d', '#FFFFFF', '00000000-0000-4000-f100-00000000000d', 'public');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by, created_at) VALUES
  (941201, 'w1', '', 1, 941101, '00000000-0000-4000-f100-00000000000a', '2026-01-05T10:00:00Z'),
  (941202, 'w2', '', 1, 941101, '00000000-0000-4000-f100-00000000000a', '2026-01-05T10:00:00Z'),
  (941203, 'w3', '', 1, 941102, '00000000-0000-4000-f100-00000000000d', '2026-01-05T10:00:00Z'),
  (941204, 'w4', '', 1, 941102, '00000000-0000-4000-f100-00000000000d', '2026-01-05T10:00:00Z');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity, created_at) VALUES
  (941201, '00000000-0000-4000-f100-00000000000b', 1, '2026-02-10T10:00:00Z'),
  (941202, '00000000-0000-4000-f100-00000000000b', 1, '2026-02-10T10:00:00Z'),
  (941203, '00000000-0000-4000-f100-00000000000b', 1, '2026-02-10T10:00:00Z'),
  (941204, '00000000-0000-4000-f100-00000000000c', 1, '2026-02-10T10:00:00Z');
INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id, quantity, completed_at, updated_at) VALUES
  ('00000000-0000-4000-f100-00000000000a', 941201, 941101, 1, '2026-05-10', '2026-05-10T10:00:00Z'),
  ('00000000-0000-4000-f100-00000000000a', 941202, 941101, 1, '2026-05-10', '2026-05-10T10:00:00Z'),
  ('00000000-0000-4000-f100-00000000000d', 941203, 941102, 1, '2026-05-10', '2026-05-10T10:00:00Z'),
  ('00000000-0000-4000-f100-00000000000d', 941204, 941102, 1, '2026-05-10', '2026-05-10T10:00:00Z');

SELECT pg_temp.act_as('00000000-0000-4000-f100-00000000000b');
SELECT pg_temp.expect_eq('recap: a friend shows with the friend name',
  public.get_my_year_recap(2026) ->> 'most_gifted_friend', 'Alice Martin');
SELECT pg_temp.act_as('00000000-0000-4000-f100-00000000000c');
SELECT pg_temp.expect_eq('recap: a stranger shows with the pseudo',
  public.get_my_year_recap(2026) ->> 'most_gifted_friend', 'fst_d');
SELECT pg_temp.act_as('00000000-0000-4000-f100-00000000000d');
SELECT pg_temp.expect_eq('recap: nothing offered is still null',
  (public.get_my_year_recap(2026) -> 'most_gifted_friend')::text, 'null');
RESET ROLE;
-- The friendship ends: the pseudo comes back
DELETE FROM public.friendships WHERE id = 941001;
SELECT pg_temp.act_as('00000000-0000-4000-f100-00000000000b');
SELECT pg_temp.expect_eq('recap: a former friend shows with the pseudo',
  public.get_my_year_recap(2026) ->> 'most_gifted_friend', 'fst_a');
RESET ROLE;

-- 5. Attributes and privileges of the helpers: not executable by clients
-- (anon, authenticated), stable, pinned search_path, SECURITY INVOKER.
DO $$
DECLARE
  f pg_proc;
BEGIN
  FOR f IN
    SELECT * FROM pg_proc
    WHERE oid IN ('public.name_seen_by(uuid, uuid)'::regprocedure,
                  'public.notification_data_for(uuid, jsonb)'::regprocedure)
  LOOP
    IF f.prosecdef THEN
      RAISE EXCEPTION 'FAIL % is SECURITY DEFINER', f.proname;
    END IF;
    IF f.provolatile <> 's' THEN
      RAISE EXCEPTION 'FAIL % is not STABLE', f.proname;
    END IF;
    IF f.proconfig IS NULL OR NOT ('search_path=""' = ANY (f.proconfig)) THEN
      RAISE EXCEPTION 'FAIL % does not pin search_path to empty (%)', f.proname, f.proconfig;
    END IF;
    IF has_function_privilege('anon', f.oid, 'EXECUTE')
       OR has_function_privilege('authenticated', f.oid, 'EXECUTE') THEN
      RAISE EXCEPTION 'FAIL % is executable by a client role', f.proname;
    END IF;
  END LOOP;
  IF NOT has_function_privilege('service_role', 'public.claim_notifications(integer)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.claim_notifications(integer)', 'EXECUTE') THEN
    RAISE EXCEPTION 'FAIL claim_notifications grants changed';
  END IF;
  IF NOT has_function_privilege('authenticated', 'public.get_my_year_recap(integer)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.get_my_year_recap(integer)', 'EXECUTE') THEN
    RAISE EXCEPTION 'FAIL get_my_year_recap grants changed';
  END IF;
  RAISE NOTICE 'ok   helpers attributes and privileges';
END $$;

SELECT pg_temp.act_as('00000000-0000-4000-f100-00000000000c');
SELECT pg_temp.expect_denied('authenticated executes name_seen_by',
  $q$SELECT public.name_seen_by('00000000-0000-4000-f100-00000000000c', '00000000-0000-4000-f100-00000000000a')$q$);
SELECT pg_temp.expect_denied('authenticated executes notification_data_for',
  $q$SELECT public.notification_data_for('00000000-0000-4000-f100-00000000000c', '{}')$q$);
SELECT pg_temp.act_as_anon();
SELECT pg_temp.expect_denied('anon executes name_seen_by',
  $q$SELECT public.name_seen_by('00000000-0000-4000-f100-00000000000c', '00000000-0000-4000-f100-00000000000a')$q$);
RESET ROLE;

ROLLBACK;
