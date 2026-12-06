-- Collaborative wishlists: invitations, membership and read rules
-- (20261204100000_wishlist_collaborators).
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

-- Functions created by postgres have no EXECUTE for PUBLIC by default
-- (20261012110000_restrict_anon_privileges): the helpers below are called
-- after switching role. Rolled back with the rest.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

-- Expects the number of rows a SELECT returns, with the current role.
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

-- Expects the statement to succeed.
CREATE FUNCTION pg_temp.expect_ok(label text, statement text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE NOTICE 'ok   % (allowed)', label;
END $$;

-- Expects the statement to fail with an error whose message contains
-- `message`.
CREATE FUNCTION pg_temp.expect_error(label text, statement text, message text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  failed boolean := false;
  err text;
BEGIN
  BEGIN
    EXECUTE statement;
  EXCEPTION WHEN OTHERS THEN
    failed := true;
    err := SQLERRM;
  END;
  IF NOT failed THEN
    RAISE EXCEPTION 'FAIL %: no error, expected "%"', label, message;
  END IF;
  IF strpos(err, message) = 0 THEN
    RAISE EXCEPTION 'FAIL %: error "%", expected "%"', label, err, message;
  END IF;
  RAISE NOTICE 'ok   % (%)', label, err;
END $$;

CREATE FUNCTION pg_temp.act_as(user_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', user_id::text, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
END $$;

-- Fixtures:
--   O: owner of the wishlists below.
--   E: accepted friend of O, accepts the invitation.
--   P: accepted friend of O, stays invited (pending).
--   X: no relation with O, booked a wish of O's public wishlist.
--   N: no relation with O.
--   F1..F9: accepted friends of O, to fill a wishlist.
--   E and P are not friends with each other.
--   950001 private, 950002 public (bookings hidden from the owner), 950003
--   archived, 950004 private (filled up to the limit).
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-c100-0000000000a0'),
  ('00000000-0000-4000-c100-0000000000e0'),
  ('00000000-0000-4000-c100-0000000000f0'),
  ('00000000-0000-4000-c100-000000000010'),
  ('00000000-0000-4000-c100-000000000020');
INSERT INTO auth.users (id)
  SELECT format('00000000-0000-4000-c100-%s', lpad(i::text, 12, '0'))::uuid
  FROM generate_series(101, 109) AS i;
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-c100-0000000000a0', 'collab_o'),
  ('00000000-0000-4000-c100-0000000000e0', 'collab_e'),
  ('00000000-0000-4000-c100-0000000000f0', 'collab_p'),
  ('00000000-0000-4000-c100-000000000010', 'collab_x'),
  ('00000000-0000-4000-c100-000000000020', 'collab_n');
INSERT INTO public.profiles (id, pseudo)
  SELECT format('00000000-0000-4000-c100-%s', lpad(i::text, 12, '0'))::uuid, 'collab_f' || i
  FROM generate_series(101, 109) AS i;
INSERT INTO public.friendships (requester_id, receiver_id, status) VALUES
  ('00000000-0000-4000-c100-0000000000a0', '00000000-0000-4000-c100-0000000000e0', 'accepted'),
  ('00000000-0000-4000-c100-0000000000f0', '00000000-0000-4000-c100-0000000000a0', 'accepted');
INSERT INTO public.friendships (requester_id, receiver_id, status)
  SELECT '00000000-0000-4000-c100-0000000000a0',
         format('00000000-0000-4000-c100-%s', lpad(i::text, 12, '0'))::uuid,
         'accepted'
  FROM generate_series(101, 109) AS i;
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility, can_owner_see_taken_wish, deleted_at) VALUES
  (950001, 'O private',  '00000000-0000-4000-c100-0000000000a0', '#FFFFFF', '00000000-0000-4000-c100-0000000000a0', 'private', false, NULL),
  (950002, 'O public',   '00000000-0000-4000-c100-0000000000a0', '#FFFFFF', '00000000-0000-4000-c100-0000000000a0', 'public',  false, NULL),
  (950003, 'O archived', '00000000-0000-4000-c100-0000000000a0', '#FFFFFF', '00000000-0000-4000-c100-0000000000a0', 'public',  false, now()),
  (950004, 'O full',     '00000000-0000-4000-c100-0000000000a0', '#FFFFFF', '00000000-0000-4000-c100-0000000000a0', 'private', false, NULL);
INSERT INTO public.wishs (id, name, description, wishlist_id, updated_by, quantity) VALUES
  (960001, 'O private wish', '', 950001, '00000000-0000-4000-c100-0000000000a0', 1),
  (960002, 'O public wish',  '', 950002, '00000000-0000-4000-c100-0000000000a0', 3);
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (960002, '00000000-0000-4000-c100-000000000010', 1);


-- Catalog: opaque primary key, unique pair, realtime, no client writes.
DO $$
DECLARE
  cols text[];
BEGIN
  SELECT array_agg(a.attname::text ORDER BY k.ord)
    INTO cols
    FROM pg_constraint c
    CROSS JOIN LATERAL unnest(c.conkey) WITH ORDINALITY AS k(attnum, ord)
    JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = k.attnum
   WHERE c.conrelid = 'public.wishlist_collaborators'::regclass AND c.contype = 'p';
  IF cols IS DISTINCT FROM ARRAY['id'] THEN
    RAISE EXCEPTION 'FAIL wishlist_collaborators primary key is %, expected {id}', cols;
  END IF;
  IF (SELECT format_type(atttypid, atttypmod) FROM pg_attribute
       WHERE attrelid = 'public.wishlist_collaborators'::regclass AND attname = 'id') <> 'uuid' THEN
    RAISE EXCEPTION 'FAIL wishlist_collaborators.id must be a uuid';
  END IF;
  IF (SELECT relreplident FROM pg_class WHERE oid = 'public.wishlist_collaborators'::regclass) <> 'f' THEN
    RAISE EXCEPTION 'FAIL wishlist_collaborators replica identity must be FULL';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
     WHERE pubname = 'supabase_realtime' AND schemaname = 'public'
       AND tablename = 'wishlist_collaborators'
  ) THEN
    RAISE EXCEPTION 'FAIL wishlist_collaborators is not in the supabase_realtime publication';
  END IF;
  IF has_table_privilege('authenticated', 'public.wishlist_collaborators', 'INSERT')
     OR has_table_privilege('authenticated', 'public.wishlist_collaborators', 'UPDATE')
     OR has_table_privilege('authenticated', 'public.wishlist_collaborators', 'DELETE') THEN
    RAISE EXCEPTION 'FAIL authenticated can write wishlist_collaborators directly';
  END IF;
  RAISE NOTICE 'ok   catalog: uuid primary key, replica identity full, realtime, read-only for clients';
END $$;


-- Invitations, as O
SELECT pg_temp.act_as('00000000-0000-4000-c100-0000000000a0');

SELECT pg_temp.expect_error('a stranger cannot be invited',
  $q$SELECT public.invite_collaborators(950001, ARRAY['00000000-0000-4000-c100-000000000020'::uuid])$q$,
  'Only accepted friends');
SELECT pg_temp.expect_error('the owner cannot invite themselves',
  $q$SELECT public.invite_collaborators(950001, ARRAY['00000000-0000-4000-c100-0000000000a0'::uuid])$q$,
  'Only accepted friends');
SELECT pg_temp.expect_error('no invitation to an archived wishlist',
  $q$SELECT public.invite_collaborators(950003, ARRAY['00000000-0000-4000-c100-0000000000e0'::uuid])$q$,
  'not owned by current user');
SELECT pg_temp.expect_ok('two friends invited to the private wishlist',
  $q$SELECT public.invite_collaborators(950001, ARRAY['00000000-0000-4000-c100-0000000000e0'::uuid, '00000000-0000-4000-c100-0000000000f0'::uuid])$q$);
SELECT pg_temp.expect_ok('inviting again is a no-op',
  $q$SELECT public.invite_collaborators(950001, ARRAY['00000000-0000-4000-c100-0000000000e0'::uuid])$q$);
SELECT pg_temp.expect_ok('the same two friends invited to the public wishlist',
  $q$SELECT public.invite_collaborators(950002, ARRAY['00000000-0000-4000-c100-0000000000e0'::uuid, '00000000-0000-4000-c100-0000000000f0'::uuid])$q$);
SELECT pg_temp.expect_count('owner reads the pending invitations',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950001 AND status = 'pending' AND invited_by = '00000000-0000-4000-c100-0000000000a0'$q$, 2);
SELECT pg_temp.expect_error('no direct insert by a client',
  $q$INSERT INTO public.wishlist_collaborators (wishlist_id, user_id) VALUES (950004, '00000000-0000-4000-c100-0000000000e0')$q$,
  'permission denied');
SELECT pg_temp.expect_count('owner role',
  $q$SELECT count(*) FROM (SELECT public.wishlist_role_of(950001) AS r) s WHERE r = 'owner'$q$, 1);

-- Limit: 9 collaborators + the owner
SELECT pg_temp.expect_ok('nine friends invited',
  $q$SELECT public.invite_collaborators(950004, ARRAY(
       SELECT format('00000000-0000-4000-c100-%s', lpad(i::text, 12, '0'))::uuid
       FROM generate_series(101, 109) AS i))$q$);
SELECT pg_temp.expect_error('a tenth member is refused',
  $q$SELECT public.invite_collaborators(950004, ARRAY['00000000-0000-4000-c100-0000000000e0'::uuid])$q$,
  'at most 10 members');
SELECT pg_temp.expect_ok('inviting a member of a full wishlist again is a no-op',
  $q$SELECT public.invite_collaborators(950004, ARRAY['00000000-0000-4000-c100-000000000101'::uuid])$q$);


-- As E, before accepting
SELECT pg_temp.act_as('00000000-0000-4000-c100-0000000000e0');

SELECT pg_temp.expect_error('an invitee cannot invite',
  $q$SELECT public.invite_collaborators(950001, ARRAY['00000000-0000-4000-c100-0000000000f0'::uuid])$q$,
  'not owned by current user');
SELECT pg_temp.expect_count('invitee reads the wishlist row',
  $q$SELECT count(*) FROM public.wishlists WHERE id = 950001$q$, 1);
SELECT pg_temp.expect_count('invitee does not read the wishes of the private wishlist',
  $q$SELECT count(*) FROM public.wishs WHERE wishlist_id = 950001$q$, 0);
SELECT pg_temp.expect_count('invitee reads their own invitation only',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950001$q$, 1);
SELECT pg_temp.expect_count('invitee reads the owner profile',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c100-0000000000a0'$q$, 1);
SELECT pg_temp.expect_count('invitee does not read the profile of another invitee who is not their friend',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c100-0000000000f0'$q$, 0);
SELECT pg_temp.expect_error('a malformed answer does not decline the invitation',
  $q$SELECT public.respond_to_invitation(950001, NULL)$q$, 'must be true or false');
SELECT pg_temp.expect_count('invitee has no role yet',
  $q$SELECT count(*) FROM (SELECT public.wishlist_role_of(950001) AS r) s WHERE r IS NULL$q$, 1);
SELECT pg_temp.expect_count('invitee does not read the bookings of the public wishlist',
  $q$SELECT count(*) FROM public.wish_taken_by_user WHERE wish_id = 960002$q$, 0);
SELECT pg_temp.expect_error('invitee cannot book in the wishlist',
  $q$INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES (960002, '00000000-0000-4000-c100-0000000000e0', 1)$q$,
  'row-level security');
SELECT pg_temp.expect_error('leaving before accepting is refused',
  $q$SELECT public.leave_wishlist(950001)$q$,
  'Not a collaborator');

-- E accepts both invitations
SELECT pg_temp.expect_ok('invitation to the private wishlist accepted',
  $q$SELECT public.respond_to_invitation(950001, true)$q$);
SELECT pg_temp.expect_ok('invitation to the public wishlist accepted',
  $q$SELECT public.respond_to_invitation(950002, true)$q$);
SELECT pg_temp.expect_error('an accepted invitation cannot be answered again',
  $q$SELECT public.respond_to_invitation(950001, true)$q$,
  'Invitation not found');
SELECT pg_temp.expect_count('member has the editor role',
  $q$SELECT count(*) FROM (SELECT public.wishlist_role_of(950001) AS r) s WHERE r = 'editor'$q$, 1);
SELECT pg_temp.expect_count('member reads the wishes of the private wishlist',
  $q$SELECT count(*) FROM public.wishs WHERE wishlist_id = 950001$q$, 1);
SELECT pg_temp.expect_count('member reads every row of the wishlist, pending included',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950001$q$, 2);
SELECT pg_temp.expect_count('member reads the profile of a pending invitee who is not their friend',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c100-0000000000f0'$q$, 1);
SELECT pg_temp.expect_count('member does not read the bookings hidden from the owner',
  $q$SELECT count(*) FROM public.wish_taken_by_user WHERE wish_id = 960002$q$, 0);
SELECT pg_temp.expect_count('member does not read the profile of the booker',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c100-000000000010'$q$, 0);
SELECT pg_temp.expect_error('member cannot book in the wishlist',
  $q$INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES (960002, '00000000-0000-4000-c100-0000000000e0', 1)$q$,
  'row-level security');
SELECT pg_temp.expect_error('member cannot remove another collaborator',
  $q$SELECT public.remove_collaborator(950001, '00000000-0000-4000-c100-0000000000f0')$q$,
  'not owned by current user');
SELECT pg_temp.expect_count('member does not read the full wishlist they are not linked to',
  $q$SELECT count(*) FROM public.wishlists WHERE id = 950004$q$, 0);

-- The owner shows the bookings: the members see them too
RESET ROLE;
UPDATE public.wishlists SET can_owner_see_taken_wish = true WHERE id = 950002;
SELECT pg_temp.act_as('00000000-0000-4000-c100-0000000000e0');
SELECT pg_temp.expect_count('member reads the bookings once the owner shows them',
  $q$SELECT count(*) FROM public.wish_taken_by_user WHERE wish_id = 960002$q$, 1);
SELECT pg_temp.expect_count('member reads the profile of the booker once the owner shows the bookings',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c100-000000000010'$q$, 1);
SELECT pg_temp.act_as('00000000-0000-4000-c100-0000000000f0');
SELECT pg_temp.expect_count('a pending invitee still reads no booking, even once the owner shows them',
  $q$SELECT count(*) FROM public.wish_taken_by_user WHERE wish_id = 960002$q$, 0);
SELECT pg_temp.expect_count('nor the profile of the booker',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c100-000000000010'$q$, 0);


-- As X: no relation with the wishlists' members
SELECT pg_temp.act_as('00000000-0000-4000-c100-000000000010');
-- Since 20261204140000 the readers of a wishlist read its accepted members.
SELECT pg_temp.expect_count('stranger reads the accepted member of the public wishlist only',
  $q$SELECT count(*) FROM public.wishlist_collaborators$q$, 1);
SELECT pg_temp.expect_count('stranger reads no row of the private wishlist',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950001$q$, 0);
SELECT pg_temp.expect_count('stranger does not read the private wishlist',
  $q$SELECT count(*) FROM public.wishlists WHERE id = 950001$q$, 0);
SELECT pg_temp.expect_count('stranger does not read the profile of a pending invitee',
  $q$SELECT count(*) FROM public.profiles WHERE id = '00000000-0000-4000-c100-0000000000f0'$q$, 0);
SELECT pg_temp.expect_ok('stranger still books in the public wishlist',
  $q$UPDATE public.wish_taken_by_user SET quantity = 2 WHERE wish_id = 960002 AND user_id = '00000000-0000-4000-c100-000000000010'$q$);


-- As P: declines
SELECT pg_temp.act_as('00000000-0000-4000-c100-0000000000f0');
SELECT pg_temp.expect_ok('invitation declined',
  $q$SELECT public.respond_to_invitation(950001, false)$q$);
SELECT pg_temp.expect_count('declined invitation is gone, wishlist row no longer read',
  $q$SELECT count(*) FROM public.wishlists WHERE id = 950001$q$, 0);


-- As E: leaves the private wishlist
SELECT pg_temp.act_as('00000000-0000-4000-c100-0000000000e0');
SELECT pg_temp.expect_ok('member leaves',
  $q$SELECT public.leave_wishlist(950001)$q$);
SELECT pg_temp.expect_count('former member no longer reads the wishes',
  $q$SELECT count(*) FROM public.wishs WHERE wishlist_id = 950001$q$, 0);


-- As O: removes E from the public wishlist, cancels P's invitation
SELECT pg_temp.act_as('00000000-0000-4000-c100-0000000000a0');
SELECT pg_temp.expect_ok('owner removes a member',
  $q$SELECT public.remove_collaborator(950002, '00000000-0000-4000-c100-0000000000e0')$q$);
SELECT pg_temp.expect_ok('owner cancels an invitation',
  $q$SELECT public.remove_collaborator(950002, '00000000-0000-4000-c100-0000000000f0')$q$);
SELECT pg_temp.expect_error('removing someone who is not linked is refused',
  $q$SELECT public.remove_collaborator(950002, '00000000-0000-4000-c100-0000000000f0')$q$,
  'Collaborator not found');
SELECT pg_temp.expect_count('no row left on the private and public wishlists',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id IN (950001, 950002)$q$, 0);

-- An invitation to a wishlist archived since cannot be accepted
SELECT pg_temp.expect_ok('E invited again to the private wishlist',
  $q$SELECT public.invite_collaborators(950001, ARRAY['00000000-0000-4000-c100-0000000000e0'::uuid])$q$);
RESET ROLE;
UPDATE public.wishlists SET deleted_at = now() WHERE id = 950001;
SELECT pg_temp.act_as('00000000-0000-4000-c100-0000000000e0');
SELECT pg_temp.expect_error('invitation to an archived wishlist cannot be accepted',
  $q$SELECT public.respond_to_invitation(950001, true)$q$,
  'Invitation not found');
-- Archiving cancels it (20261204140000_collaborators_for_wishlist_readers)
SELECT pg_temp.expect_count('the invitation is gone with the archive',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950001$q$, 0);


-- Invariants, whoever writes
RESET ROLE;
SELECT pg_temp.expect_error('the owner is never a collaborator',
  $q$INSERT INTO public.wishlist_collaborators (wishlist_id, user_id) VALUES (950002, '00000000-0000-4000-c100-0000000000a0')$q$,
  'cannot be one of its collaborators');
SELECT pg_temp.expect_error('responded_at goes with the accepted status',
  $q$INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status) VALUES (950002, '00000000-0000-4000-c100-0000000000e0', 'accepted')$q$,
  'wishlist_collaborators_responded_at_check');
DELETE FROM public.wishlists WHERE id = 950004;
SELECT pg_temp.expect_count('deleting a wishlist deletes its collaborators',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950004$q$, 0);

-- The end of a friendship cancels the pending invitations, not the members
RESET ROLE;
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, responded_at, invited_by) VALUES
  (950002, '00000000-0000-4000-c100-0000000000e0', 'accepted', now(), '00000000-0000-4000-c100-0000000000a0'),
  (950002, '00000000-0000-4000-c100-0000000000f0', 'pending',  NULL,  '00000000-0000-4000-c100-0000000000a0');
UPDATE public.friendships SET status = 'blocked'
  WHERE '00000000-0000-4000-c100-0000000000f0' IN (requester_id, receiver_id)
    AND '00000000-0000-4000-c100-0000000000a0' IN (requester_id, receiver_id);
DELETE FROM public.friendships
  WHERE '00000000-0000-4000-c100-0000000000e0' IN (requester_id, receiver_id)
    AND '00000000-0000-4000-c100-0000000000a0' IN (requester_id, receiver_id);
SELECT pg_temp.expect_count('the pending invitation of a blocked friend is cancelled',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950002 AND user_id = '00000000-0000-4000-c100-0000000000f0'$q$, 0);
SELECT pg_temp.expect_count('a member who is no longer a friend stays',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950002 AND user_id = '00000000-0000-4000-c100-0000000000e0'$q$, 1);

-- The path the app takes: one of the two deletes the friendship (the policy
-- only lets a friendship go from pending to accepted, never to blocked)
RESET ROLE;
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, invited_by) VALUES
  (950002, '00000000-0000-4000-c100-000000000101', 'pending', '00000000-0000-4000-c100-0000000000a0'),
  (950002, '00000000-0000-4000-c100-000000000102', 'pending', '00000000-0000-4000-c100-0000000000a0');
SELECT pg_temp.act_as('00000000-0000-4000-c100-000000000101');
SELECT pg_temp.expect_ok('the invitee removes the owner from their friends',
  $q$DELETE FROM public.friendships WHERE '00000000-0000-4000-c100-0000000000a0' IN (requester_id, receiver_id) AND '00000000-0000-4000-c100-000000000101' IN (requester_id, receiver_id)$q$);
SELECT pg_temp.act_as('00000000-0000-4000-c100-0000000000a0');
SELECT pg_temp.expect_ok('the owner removes the other invitee from their friends',
  $q$DELETE FROM public.friendships WHERE '00000000-0000-4000-c100-0000000000a0' IN (requester_id, receiver_id) AND '00000000-0000-4000-c100-000000000102' IN (requester_id, receiver_id)$q$);
RESET ROLE;
SELECT pg_temp.expect_count('the friendship deleted by the invitee cancels the invitation',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950002 AND user_id = '00000000-0000-4000-c100-000000000101'$q$, 0);
SELECT pg_temp.expect_count('the friendship deleted by the owner cancels the invitation',
  $q$SELECT count(*) FROM public.wishlist_collaborators WHERE wishlist_id = 950002 AND user_id = '00000000-0000-4000-c100-000000000102'$q$, 0);

ROLLBACK;
