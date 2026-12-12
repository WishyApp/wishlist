-- Dispatch of the push notifications (20261208120000): the claim of the rows
-- by send-push (claim_notifications), the end of a send (finish_notification,
-- skip_notification, release_notifications), the call of send-push by the
-- insert trigger and the per-minute cron, and the rights of the service role.
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error. The Vault secrets are created
-- in the transaction only (section 7): before that, nothing calls send-push,
-- as in CI and on a fresh local database.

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

CREATE FUNCTION pg_temp.act_as(user_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', user_id::text, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
END $$;

-- What send-push got from claim_notifications, filled as service_role.
CREATE TEMP TABLE claimed (id uuid, type public.notification_type, data jsonb, tokens jsonb, claimed_at timestamptz);
GRANT ALL ON claimed TO PUBLIC;

-- Fixtures.
--   A: two devices, recipient of most rows, owner of the list 992700
--   B: no device
--   C: accepted collaborator of 992700
--   D: left 992700 (accepted, then removed)
--   E: owner of 992701, archived
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-e700-0000000000a1'), ('00000000-0000-4000-e700-0000000000b1'),
  ('00000000-0000-4000-e700-0000000000c1'), ('00000000-0000-4000-e700-0000000000d1'),
  ('00000000-0000-4000-e700-0000000000e1');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'nd_a'), ('00000000-0000-4000-e700-0000000000b1', 'nd_b'),
  ('00000000-0000-4000-e700-0000000000c1', 'nd_c'), ('00000000-0000-4000-e700-0000000000d1', 'nd_d'),
  ('00000000-0000-4000-e700-0000000000e1', 'nd_e');
INSERT INTO public.device_tokens (token, user_id, platform, locale) VALUES
  ('nd-a-1', '00000000-0000-4000-e700-0000000000a1', 'android', 'fr'),
  ('nd-a-2', '00000000-0000-4000-e700-0000000000a1', 'ios', 'en'),
  ('nd-c-1', '00000000-0000-4000-e700-0000000000c1', 'android', 'hy'),
  ('nd-d-1', '00000000-0000-4000-e700-0000000000d1', 'android', 'fr'),
  ('nd-e-1', '00000000-0000-4000-e700-0000000000e1', 'ios', 'fr');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (992700, 'Shared', '00000000-0000-4000-e700-0000000000a1', '#FFFFFF', '00000000-0000-4000-e700-0000000000a1', 'public'),
  (992701, 'Archived', '00000000-0000-4000-e700-0000000000e1', '#FFFFFF', '00000000-0000-4000-e700-0000000000e1', 'public');
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, responded_at) VALUES
  (992700, '00000000-0000-4000-e700-0000000000c1', 'accepted', now()),
  (992700, '00000000-0000-4000-e700-0000000000d1', 'accepted', now());
DELETE FROM public.wishlist_collaborators
  WHERE wishlist_id = 992700 AND user_id = '00000000-0000-4000-e700-0000000000d1';
UPDATE public.wishlists SET deleted_at = now() WHERE id = 992701;
-- Receipt requests of A's wishes (booked by B): Lamp is pending, Cups has no
-- request any more, Book was answered. D has a pending invitation to 992700.
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (992801, 'Lamp', '', 1, 992700, '00000000-0000-4000-e700-0000000000a1'),
  (992802, 'Cups', '', 1, 992700, '00000000-0000-4000-e700-0000000000a1'),
  (992803, 'Book', '', 1, 992700, '00000000-0000-4000-e700-0000000000a1'),
  (992804, 'Tent', '', 2, 992700, '00000000-0000-4000-e700-0000000000a1');
INSERT INTO public.wish_taken_by_user (wish_id, user_id, quantity) VALUES
  (992801, '00000000-0000-4000-e700-0000000000b1', 1),
  (992802, '00000000-0000-4000-e700-0000000000b1', 1),
  (992803, '00000000-0000-4000-e700-0000000000b1', 1),
  (992804, '00000000-0000-4000-e700-0000000000b1', 1),
  (992804, '00000000-0000-4000-e700-0000000000c1', 1);
INSERT INTO public.receipt_requests
  (booker_id, wish_id, owner_id, booker_pseudo, owner_pseudo, answer, answered_at) VALUES
  ('00000000-0000-4000-e700-0000000000b1', 992801, '00000000-0000-4000-e700-0000000000a1', 'nd_b', 'nd_a', NULL, NULL),
  ('00000000-0000-4000-e700-0000000000b1', 992803, '00000000-0000-4000-e700-0000000000a1', 'nd_b', 'nd_a', 'not_received', now()),
  -- Tent: B and C both asked; B was answered, C is waiting.
  ('00000000-0000-4000-e700-0000000000b1', 992804, '00000000-0000-4000-e700-0000000000a1', 'nd_b', 'nd_a', 'not_received', now()),
  ('00000000-0000-4000-e700-0000000000c1', 992804, '00000000-0000-4000-e700-0000000000a1', 'nd_c', 'nd_a', NULL, NULL);
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status) VALUES
  (992700, '00000000-0000-4000-e700-0000000000d1', 'pending');
-- Only the rows of this file below.
DELETE FROM public.notifications;

-- 1. Rows that are not claimable.
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, status, send_after, claimed_at, attempts) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'future', '{}', 'pending', now() + interval '5 minutes', NULL, 0),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'sending-recent', '{}', 'sending', now() - interval '1 hour', now() - interval '4 minutes', 0),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'failed-3', '{}', 'failed', now() - interval '1 hour', now() - interval '1 hour', 3),
  -- Backoff: 5 minutes after a first failure, 25 after a second.
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'failed-1-backoff', '{}', 'failed', now() - interval '1 hour', now() - interval '4 minutes', 1),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'failed-2-backoff', '{}', 'failed', now() - interval '1 hour', now() - interval '24 minutes', 2),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'sent', '{}', 'sent', now() - interval '1 hour', now() - interval '1 hour', 0),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'skipped', '{}', 'skipped', now() - interval '1 hour', now() - interval '1 hour', 0);

SELECT pg_temp.expect_value('nothing claimable: the cron predicate is false',
  $q$SELECT public.has_claimable_notifications()::text$q$, 'false');

-- Without Vault secrets, a due insert calls nothing.
SELECT pg_temp.expect_count('no secret: the insert trigger calls nothing',
  $q$SELECT count(*) FROM net.http_request_queue$q$, 0);

-- 2. Claimable rows, and rows the claim skips.
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, status, send_after, claimed_at, attempts, delivered_tokens) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'due', '{}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'sending-stale', '{}', 'sending', now() - interval '1 hour', now() - interval '6 minutes', 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'failed-2', '{}', 'failed', now() - interval '1 hour', now() - interval '1 hour', 2, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'partly-delivered', '{}', 'failed', now() - interval '1 hour', now() - interval '1 hour', 1, ARRAY[public.token_hash('nd-a-1')]),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'all-delivered', '{}', 'failed', now() - interval '1 hour', now() - interval '1 hour', 1, ARRAY[public.token_hash('nd-a-1'), public.token_hash('nd-a-2')]),
  ('00000000-0000-4000-e700-0000000000b1', 'christmas_reminder', 'no-device', '{}', 'pending', now(), NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'collab_wishes_added', 'collab-owner',
   '{"wishlist_id": 992700, "actor_id": "00000000-0000-4000-e700-0000000000c1"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000c1', 'collab_wishes_added', 'collab-member',
   '{"wishlist_id": 992700, "actor_id": "00000000-0000-4000-e700-0000000000a1"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000d1', 'collab_wishes_added', 'collab-left',
   '{"wishlist_id": 992700, "actor_id": "00000000-0000-4000-e700-0000000000a1"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000e1', 'collab_wishes_added', 'collab-archived',
   '{"wishlist_id": 992701, "actor_id": "00000000-0000-4000-e700-0000000000a1"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000e1', 'collab_wishes_added', 'collab-deleted',
   '{"wishlist_id": 992799, "actor_id": "00000000-0000-4000-e700-0000000000a1"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'collab_wishes_added', 'collab-malformed',
   '{"wishlist_id": "abc", "actor_id": "00000000-0000-4000-e700-0000000000c1"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  -- A run that died with the row at 1 attempt: taken back, its 3rd send.
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'sending-stale-1', '{}', 'sending', now() - interval '1 hour', now() - interval '6 minutes', 1, '{}'),
  -- A run that died with the row at 2 attempts: the row fails for good, it
  -- would be the 4th send.
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'sending-stale-cap', '{}', 'sending', now() - interval '1 hour', now() - interval '6 minutes', 2, '{}'),
  -- A request waiting is sent; a request gone or answered is skipped. The key
  -- is '<request id>:<requested_at>', the claim checks that very request.
  ('00000000-0000-4000-e700-0000000000a1', 'receipt_requested',
   (SELECT id::text FROM public.receipt_requests WHERE wish_id = 992801) || ':receipt-pending',
   '{"wish_id": 992801, "wishlist_id": 992700, "booker_pseudo": "nd_b", "wish_name": "Lamp"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'receipt_requested', gen_random_uuid()::text || ':receipt-cancelled',
   '{"wish_id": 992802, "wishlist_id": 992700, "booker_pseudo": "nd_b", "wish_name": "Cups"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'receipt_requested',
   (SELECT id::text FROM public.receipt_requests WHERE wish_id = 992803) || ':receipt-answered',
   '{"wish_id": 992803, "wishlist_id": 992700, "booker_pseudo": "nd_b", "wish_name": "Book"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'receipt_requested', 'receipt-malformed',
   '{"wish_id": "abc"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  -- Two bookers on one wish: B's request was answered, C's is waiting. B's
  -- notification is skipped although the wish has a pending request.
  ('00000000-0000-4000-e700-0000000000a1', 'receipt_requested',
   (SELECT id::text FROM public.receipt_requests WHERE wish_id = 992804 AND booker_id = '00000000-0000-4000-e700-0000000000b1') || ':receipt-b-answered',
   '{"wish_id": 992804, "wishlist_id": 992700, "booker_pseudo": "nd_b", "wish_name": "Tent"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'receipt_requested',
   (SELECT id::text FROM public.receipt_requests WHERE wish_id = 992804 AND booker_id = '00000000-0000-4000-e700-0000000000c1') || ':receipt-c-pending',
   '{"wish_id": 992804, "wishlist_id": 992700, "booker_pseudo": "nd_c", "wish_name": "Tent"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  -- Same for an invitation: pending is sent; answered (C is a member) or
  -- cancelled (E has none) is skipped.
  ('00000000-0000-4000-e700-0000000000d1', 'collab_invited', 'invite-pending',
   '{"wishlist_id": 992700, "wishlist_name": "Shared", "actor_pseudo": "nd_a"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000c1', 'collab_invited', 'invite-accepted',
   '{"wishlist_id": 992700, "wishlist_name": "Shared", "actor_pseudo": "nd_a"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000e1', 'collab_invited', 'invite-cancelled',
   '{"wishlist_id": 992700, "wishlist_name": "Shared", "actor_pseudo": "nd_a"}', 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  -- More than 24 hours late (an outage): skipped, never sent.
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'late-pending', '{}', 'pending', now() - interval '25 hours', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'late-failed', '{}', 'failed', now() - interval '25 hours', now() - interval '1 hour', 1, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'late-23h', '{}', 'pending', now() - interval '23 hours', NULL, 0, '{}'),
  -- friend_birthday: skipped once the birthday is past.
  ('00000000-0000-4000-e700-0000000000a1', 'friend_birthday', 'birthday-past',
   jsonb_build_object('friend_id', '00000000-0000-4000-e700-0000000000c1', 'friend_pseudo', 'nd_c',
                      'birthday', public.paris_today() - 1), 'pending', now() - interval '1 minute', NULL, 0, '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'friend_birthday', 'birthday-soon',
   jsonb_build_object('friend_id', '00000000-0000-4000-e700-0000000000c1', 'friend_pseudo', 'nd_c',
                      'birthday', public.paris_today() + 7), 'pending', now() - interval '1 minute', NULL, 0, '{}');

SELECT pg_temp.expect_value('claimable rows: the cron predicate is true',
  $q$SELECT public.has_claimable_notifications()::text$q$, 'true');

-- 3. Rights.
SELECT pg_temp.act_as('00000000-0000-4000-e700-0000000000a1');
SELECT pg_temp.expect_denied('claim_notifications not executable by authenticated',
  $q$SELECT * FROM public.claim_notifications()$q$);
SELECT pg_temp.expect_denied('finish_notification not executable by authenticated',
  $q$SELECT public.finish_notification(gen_random_uuid(), now(), '{}', NULL)$q$);
SELECT pg_temp.expect_denied('skip_notification not executable by authenticated',
  $q$SELECT public.skip_notification(gen_random_uuid(), now())$q$);
SELECT pg_temp.expect_denied('release_notifications not executable by authenticated',
  $q$SELECT public.release_notifications(ARRAY[gen_random_uuid()], now())$q$);
SELECT pg_temp.expect_denied('has_claimable_notifications not executable by authenticated',
  $q$SELECT public.has_claimable_notifications()$q$);
SELECT pg_temp.expect_denied('call_send_push not executable by authenticated',
  $q$SELECT public.call_send_push()$q$);
RESET ROLE;
SET LOCAL ROLE anon;
SELECT pg_temp.expect_denied('claim_notifications not executable by anon',
  $q$SELECT * FROM public.claim_notifications()$q$);
RESET ROLE;
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_denied('call_send_push not executable by service_role',
  $q$SELECT public.call_send_push()$q$);
SELECT pg_temp.expect_denied('has_claimable_notifications not executable by service_role',
  $q$SELECT public.has_claimable_notifications()$q$);
RESET ROLE;

-- 4. The claim, as send-push does it.
SET LOCAL ROLE service_role;
-- 100: more fixtures than the default batch.
INSERT INTO claimed SELECT * FROM public.claim_notifications(100);
RESET ROLE;

SELECT pg_temp.expect_value('claims the due, stale, retryable rows and the members'' collab rows',
  $q$SELECT string_agg(regexp_replace(n.dedupe_key, '^[0-9a-f-]{36}:', ''), ',' ORDER BY regexp_replace(n.dedupe_key, '^[0-9a-f-]{36}:', ''))
     FROM claimed c JOIN public.notifications n ON n.id = c.id$q$,
  'birthday-soon,collab-member,collab-owner,due,failed-2,invite-pending,late-23h,partly-delivered,receipt-c-pending,receipt-pending,sending-stale,sending-stale-1');
SELECT pg_temp.expect_count('claimed rows are sending, claimed now, and claimed_at is returned',
  $q$SELECT count(*) FROM claimed c JOIN public.notifications n ON n.id = c.id
     WHERE n.status = 'sending' AND n.claimed_at = now() AND c.claimed_at = now()$q$, 12);
SELECT pg_temp.expect_value('taking back a stale sending row counts an attempt',
  $q$SELECT attempts::text FROM public.notifications WHERE dedupe_key = 'sending-stale'$q$, '1');
SELECT pg_temp.expect_value('a stale row at 1 attempt is taken back for its 3rd send',
  $q$SELECT attempts::text FROM public.notifications WHERE dedupe_key = 'sending-stale-1' AND status = 'sending'$q$, '2');
SELECT pg_temp.expect_count('a stale sending row whose take back would be the 4th send fails for good, not returned',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key = 'sending-stale-cap' AND status = 'failed' AND attempts = 3
       AND last_error = 'claim expired'
       AND id NOT IN (SELECT id FROM claimed)$q$, 1);
SELECT pg_temp.expect_value('not claimed: failed rows still in their backoff',
  $q$SELECT string_agg(dedupe_key || ' ' || status::text, ',' ORDER BY dedupe_key) FROM public.notifications
     WHERE dedupe_key IN ('failed-1-backoff', 'failed-2-backoff') AND claimed_at < now()$q$,
  'failed-1-backoff failed,failed-2-backoff failed');
SELECT pg_temp.expect_value('rows more than 24 hours late are skipped, pending or failed',
  $q$SELECT string_agg(dedupe_key || ' ' || status::text, ',' ORDER BY dedupe_key) FROM public.notifications
     WHERE dedupe_key IN ('late-pending', 'late-failed')$q$,
  'late-failed skipped,late-pending skipped');
SELECT pg_temp.expect_value('friend_birthday skipped once the birthday is past',
  $q$SELECT status::text FROM public.notifications WHERE dedupe_key = 'birthday-past'$q$, 'skipped');
SELECT pg_temp.expect_value('collab_wishes_added with a malformed wishlist_id is skipped, the claim goes on',
  $q$SELECT status::text FROM public.notifications WHERE dedupe_key = 'collab-malformed'$q$, 'skipped');
SELECT pg_temp.expect_count('not claimed: a row due in 5 minutes stays pending',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key = 'future' AND status = 'pending' AND claimed_at IS NULL$q$, 1);
SELECT pg_temp.expect_count('not claimed: a row sending for less than 5 minutes',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key = 'sending-recent' AND claimed_at = now() - interval '4 minutes'$q$, 1);
SELECT pg_temp.expect_count('not claimed: a failed row with 3 attempts',
  $q$SELECT count(*) FROM public.notifications WHERE dedupe_key = 'failed-3' AND status = 'failed'$q$, 1);
SELECT pg_temp.expect_count('not claimed: sent and skipped rows stay as they are',
  $q$SELECT count(*) FROM public.notifications
     WHERE (dedupe_key = 'sent' AND status = 'sent') OR (dedupe_key = 'skipped' AND status = 'skipped')$q$, 2);

SELECT pg_temp.expect_value('type and data are returned',
  $q$SELECT c.type::text || ' ' || (c.data ->> 'wishlist_id')
     FROM claimed c JOIN public.notifications n ON n.id = c.id WHERE n.dedupe_key = 'collab-owner'$q$,
  'collab_wishes_added 992700');
SELECT pg_temp.expect_value('tokens: every device of the recipient',
  $q$SELECT c.tokens::text FROM claimed c JOIN public.notifications n ON n.id = c.id WHERE n.dedupe_key = 'due'$q$,
  '[{"token": "nd-a-1", "locale": "fr", "platform": "android"}, {"token": "nd-a-2", "locale": "en", "platform": "ios"}]');
SELECT pg_temp.expect_value('tokens exclude delivered_tokens',
  $q$SELECT c.tokens::text FROM claimed c JOIN public.notifications n ON n.id = c.id WHERE n.dedupe_key = 'partly-delivered'$q$,
  '[{"token": "nd-a-2", "locale": "en", "platform": "ios"}]');

SELECT pg_temp.expect_value('row without token is skipped',
  $q$SELECT status::text FROM public.notifications WHERE dedupe_key = 'no-device'$q$, 'skipped');
SELECT pg_temp.expect_value('row whose tokens all got it already is skipped',
  $q$SELECT status::text FROM public.notifications WHERE dedupe_key = 'all-delivered'$q$, 'skipped');
SELECT pg_temp.expect_value('collab_wishes_added skipped when the recipient left the list',
  $q$SELECT status::text FROM public.notifications WHERE dedupe_key = 'collab-left'$q$, 'skipped');
SELECT pg_temp.expect_value('collab_wishes_added skipped when the list is archived',
  $q$SELECT status::text FROM public.notifications WHERE dedupe_key = 'collab-archived'$q$, 'skipped');
SELECT pg_temp.expect_value('collab_wishes_added skipped when the list no longer exists',
  $q$SELECT status::text FROM public.notifications WHERE dedupe_key = 'collab-deleted'$q$, 'skipped');

SELECT pg_temp.expect_value('receipt_requested skipped when the request is gone or answered, or malformed',
  $q$SELECT string_agg(t || ' ' || status::text, ',' ORDER BY t)
     FROM (SELECT regexp_replace(dedupe_key, '^[0-9a-f-]{36}:', '') AS t, status FROM public.notifications
           WHERE type = 'receipt_requested') x
     WHERE t LIKE 'receipt-%'$q$,
  'receipt-answered skipped,receipt-b-answered skipped,receipt-c-pending sending,receipt-cancelled skipped,receipt-malformed skipped,receipt-pending sending');
SELECT pg_temp.expect_value('collab_invited skipped when the invitation is gone or answered',
  $q$SELECT string_agg(dedupe_key || ' ' || status::text, ',' ORDER BY dedupe_key) FROM public.notifications
     WHERE dedupe_key IN ('invite-pending', 'invite-accepted', 'invite-cancelled')$q$,
  'invite-accepted skipped,invite-cancelled skipped,invite-pending sending');

SELECT pg_temp.expect_value('everything claimable was claimed: the cron predicate is false',
  $q$SELECT public.has_claimable_notifications()::text$q$, 'false');

-- A second claim takes nothing: the rows are sending since now.
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_count('does not claim a row already sending',
  $q$SELECT count(*) FROM public.claim_notifications()$q$, 0);
RESET ROLE;

-- 5. End of a send.
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_value('finish_notification reports the update',
  $q$SELECT string_agg(public.finish_notification(c.id, c.claimed_at, ARRAY['nd-a-1', 'nd-a-2'], NULL)::text, ',')
     FROM claimed c JOIN public.notifications n ON n.id = c.id WHERE n.dedupe_key = 'due'$q$, 'true');
SELECT public.finish_notification(c.id, c.claimed_at, ARRAY['nd-a-2'], NULL)
  FROM claimed c JOIN public.notifications n ON n.id = c.id WHERE n.dedupe_key = 'partly-delivered';
SELECT public.finish_notification(c.id, c.claimed_at, ARRAY['nd-a-1'], 'fcm 500')
  FROM claimed c JOIN public.notifications n ON n.id = c.id WHERE n.dedupe_key = 'sending-stale';
SELECT public.finish_notification(c.id, c.claimed_at, ARRAY[]::text[], 'fcm 503')
  FROM claimed c JOIN public.notifications n ON n.id = c.id WHERE n.dedupe_key = 'failed-2';
SELECT public.skip_notification(c.id, c.claimed_at)
  FROM claimed c JOIN public.notifications n ON n.id = c.id WHERE n.dedupe_key = 'collab-owner';
RESET ROLE;

SELECT pg_temp.expect_count('finish sent: status, sent_at, delivered_tokens (hashes)',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key = 'due' AND status = 'sent' AND sent_at = now()
       AND delivered_tokens = ARRAY(SELECT public.token_hash(t) FROM unnest('{nd-a-1,nd-a-2}'::text[]) AS t ORDER BY 1) AND attempts = 0 AND last_error IS NULL$q$, 1);
SELECT pg_temp.expect_count('delivered_tokens never holds a raw token',
  $q$SELECT count(*) FROM public.notifications n, unnest(n.delivered_tokens) AS t WHERE t LIKE 'nd-%'$q$, 0);
SELECT pg_temp.expect_count('finish sent: delivered_tokens add up',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key = 'partly-delivered' AND status = 'sent'
       AND delivered_tokens = ARRAY(SELECT public.token_hash(t) FROM unnest('{nd-a-1,nd-a-2}'::text[]) AS t ORDER BY 1) AND attempts = 1$q$, 1);
SELECT pg_temp.expect_count('finish failed: status, attempts + 1, last_error, delivered_tokens',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key = 'sending-stale' AND status = 'failed' AND sent_at IS NULL
       AND attempts = 2 AND last_error = 'fcm 500' AND delivered_tokens = ARRAY(SELECT public.token_hash(t) FROM unnest('{nd-a-1}'::text[]) AS t ORDER BY 1)$q$, 1);
SELECT pg_temp.expect_count('finish failed on the third attempt',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key = 'failed-2' AND status = 'failed' AND attempts = 3 AND last_error = 'fcm 503'$q$, 1);
SELECT pg_temp.expect_value('skip_notification',
  $q$SELECT status::text FROM public.notifications WHERE dedupe_key = 'collab-owner'$q$, 'skipped');

-- The retry waits for the backoff (25 minutes after a second attempt), then
-- goes to the device that did not get it only; the third failure is not
-- retried.
UPDATE public.notifications SET claimed_at = now() - interval '24 minutes'
  WHERE dedupe_key IN ('sending-stale', 'failed-2');
SET LOCAL ROLE service_role;
TRUNCATE claimed;
INSERT INTO claimed SELECT * FROM public.claim_notifications();
RESET ROLE;
SELECT pg_temp.expect_count('no retry before the backoff is over',
  $q$SELECT count(*) FROM claimed$q$, 0);
UPDATE public.notifications SET claimed_at = now() - interval '26 minutes'
  WHERE dedupe_key IN ('sending-stale', 'failed-2');
SET LOCAL ROLE service_role;
INSERT INTO claimed SELECT * FROM public.claim_notifications();
RESET ROLE;
SELECT pg_temp.expect_value('retries failed rows under 3 attempts, to the devices left',
  $q$SELECT string_agg(n.dedupe_key || ' ' || c.tokens::text, ',')
     FROM claimed c JOIN public.notifications n ON n.id = c.id$q$,
  'sending-stale [{"token": "nd-a-2", "locale": "en", "platform": "ios"}]');

-- A run that lost its row: another run took it back after 5 minutes. The late
-- finish and skip of the first run change nothing.
UPDATE public.notifications SET claimed_at = now() - interval '6 minutes'
  WHERE dedupe_key = 'birthday-soon';
CREATE TEMP TABLE old_ticket AS
  SELECT id, claimed_at FROM public.notifications WHERE dedupe_key = 'birthday-soon';
GRANT ALL ON old_ticket TO PUBLIC;
SET LOCAL ROLE service_role;
TRUNCATE claimed;
INSERT INTO claimed SELECT * FROM public.claim_notifications();
SELECT pg_temp.expect_value('late finish after a take-back is a no-op',
  $q$SELECT public.finish_notification(o.id, o.claimed_at, ARRAY['nd-a-1'], NULL)::text FROM old_ticket o$q$,
  'false');
SELECT pg_temp.expect_value('late skip after a take-back is a no-op',
  $q$SELECT public.skip_notification(o.id, o.claimed_at)::text FROM old_ticket o$q$, 'false');
RESET ROLE;
SELECT pg_temp.expect_count('the row stays with the run that took it back',
  $q$SELECT count(*) FROM public.notifications n JOIN claimed c ON c.id = n.id
     WHERE n.dedupe_key = 'birthday-soon' AND n.status = 'sending' AND n.claimed_at = now()
       AND n.delivered_tokens = '{}' AND n.attempts = 1$q$, 1);
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_value('the current run finishes it',
  $q$SELECT public.finish_notification(c.id, c.claimed_at, ARRAY['nd-a-1', 'nd-a-2'], NULL)::text
     FROM claimed c$q$, 'true');
RESET ROLE;

-- Release: a run out of time gives back the rows it did not process.
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'release-1', '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'release-2', '{}');
SET LOCAL ROLE service_role;
TRUNCATE claimed;
INSERT INTO claimed SELECT * FROM public.claim_notifications();
SELECT pg_temp.expect_value('release with another claim ticket releases nothing',
  $q$SELECT public.release_notifications(array_agg(c.id), now() - interval '1 minute')::text FROM claimed c$q$, '0');
SELECT pg_temp.expect_value('release_notifications gives the rows back',
  $q$SELECT public.release_notifications(array_agg(c.id), min(c.claimed_at))::text FROM claimed c$q$, '2');
RESET ROLE;
SELECT pg_temp.expect_count('released rows are pending again, attempts unchanged',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key IN ('release-1', 'release-2') AND status = 'pending'
       AND claimed_at IS NULL AND attempts = 0$q$, 2);
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_count('released rows are claimed by the next run',
  $q$SELECT count(*) FROM public.claim_notifications()$q$, 2);
RESET ROLE;
UPDATE public.notifications SET status = 'sent' WHERE dedupe_key IN ('release-1', 'release-2');

-- A row claimed from failed keeps its backoff when released.
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, status, send_after, claimed_at, attempts, last_error) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'release-failed', '{}', 'failed',
   now() - interval '1 hour', now() - interval '10 minutes', 1, 'fcm 500');
SET LOCAL ROLE service_role;
TRUNCATE claimed;
INSERT INTO claimed SELECT * FROM public.claim_notifications();
SELECT pg_temp.expect_value('the failed row was claimed',
  $q$SELECT count(*)::text FROM claimed$q$, '1');
SELECT public.release_notifications(array_agg(c.id), min(c.claimed_at)) FROM claimed c;
RESET ROLE;
SELECT pg_temp.expect_count('released failed row: failed again, attempts and error kept, claimed_at set back by its backoff',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key = 'release-failed' AND status = 'failed' AND attempts = 1
       AND last_error = 'fcm 500' AND claimed_at < now() - interval '5 minutes'$q$, 1);
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_count('released failed row is claimable at once, the aborted claim did not restart its backoff',
  $q$SELECT count(*) FROM public.claim_notifications()$q$, 1);
RESET ROLE;
UPDATE public.notifications SET status = 'sent' WHERE dedupe_key = 'release-failed';

-- A backlog of stale rows in front of a live one: 60 rows more than 24 hours
-- late (older than the live row) are skipped, and the claim goes on to return
-- the live row in the same call, with a batch of 25.
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, send_after)
SELECT '00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'stale-' || i, '{}',
       now() - interval '30 hours' - i * interval '1 minute'
FROM generate_series(1, 60) AS i;
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, send_after)
VALUES ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'live-behind-backlog', '{}', now() - interval '1 minute');
SET LOCAL ROLE service_role;
TRUNCATE claimed;
INSERT INTO claimed SELECT * FROM public.claim_notifications(25);
RESET ROLE;
SELECT pg_temp.expect_value('the claim goes past a whole batch of skipped rows and returns the live one',
  $q$SELECT string_agg(n.dedupe_key, ',') FROM claimed c JOIN public.notifications n ON n.id = c.id$q$,
  'live-behind-backlog');
SELECT pg_temp.expect_count('the 60 stale rows are skipped',
  $q$SELECT count(*) FROM public.notifications WHERE dedupe_key LIKE 'stale-%' AND status = 'skipped'$q$, 60);
UPDATE public.notifications SET status = 'sent' WHERE dedupe_key = 'live-behind-backlog';

-- The loop stops after 40 batches of 25 (1000 rows) so that a call cannot run
-- for ever: 1100 stale rows in front of a live one, the first call skips 1000
-- and returns nothing, the next one goes on and returns the live row.
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, send_after)
SELECT '00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'cap-stale-' || i, '{}',
       now() - interval '30 hours' - i * interval '1 minute'
FROM generate_series(1, 1100) AS i;
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, send_after)
VALUES ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'cap-live', '{}', now() - interval '1 minute');
SET LOCAL ROLE service_role;
TRUNCATE claimed;
INSERT INTO claimed SELECT * FROM public.claim_notifications(25);
RESET ROLE;
SELECT pg_temp.expect_count('claim loop cap: the first call returns nothing after 40 batches',
  $q$SELECT count(*) FROM claimed$q$, 0);
SELECT pg_temp.expect_count('claim loop cap: exactly 1000 rows were skipped',
  $q$SELECT count(*) FROM public.notifications WHERE dedupe_key LIKE 'cap-stale-%' AND status = 'skipped'$q$, 1000);
SET LOCAL ROLE service_role;
INSERT INTO claimed SELECT * FROM public.claim_notifications(25);
RESET ROLE;
SELECT pg_temp.expect_value('claim loop cap: the next call skips the 100 left and returns the live row',
  $q$SELECT string_agg(n.dedupe_key, ',') FROM claimed c JOIN public.notifications n ON n.id = c.id$q$, 'cap-live');
SELECT pg_temp.expect_count('claim loop cap: all 1100 stale rows skipped',
  $q$SELECT count(*) FROM public.notifications WHERE dedupe_key LIKE 'cap-stale-%' AND status = 'skipped'$q$, 1100);
UPDATE public.notifications SET status = 'sent' WHERE dedupe_key = 'cap-live';

-- A friend_request or friend_accepted whose friendship went away (or changed)
-- while its row was being sent, then released, is skipped by the next claim.
-- The key of a request is '<requester id>:<day>', of an acceptance the id of
-- the friendship.
INSERT INTO public.friendships (id, requester_id, receiver_id, status) VALUES
  (994001, '00000000-0000-4000-e700-0000000000c1', '00000000-0000-4000-e700-0000000000a1', 'pending'),
  (994002, '00000000-0000-4000-e700-0000000000e1', '00000000-0000-4000-e700-0000000000a1', 'accepted'),
  (994003, '00000000-0000-4000-e700-0000000000d1', '00000000-0000-4000-e700-0000000000a1', 'accepted');
-- The friendship trigger queued the request of C itself: start from the fixtures.
DELETE FROM public.notifications WHERE type IN ('friend_request', 'friend_accepted');
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, send_after) VALUES
  -- request of C: still pending, sent
  ('00000000-0000-4000-e700-0000000000a1', 'friend_request', '00000000-0000-4000-e700-0000000000c1:2026-12-01', '{}', now() - interval '1 minute'),
  -- request of B: no friendship any more (cancelled), skipped
  ('00000000-0000-4000-e700-0000000000a1', 'friend_request', '00000000-0000-4000-e700-0000000000b1:2026-12-01', '{}', now() - interval '1 minute'),
  -- request of D: the friendship was accepted meanwhile, skipped
  ('00000000-0000-4000-e700-0000000000a1', 'friend_request', '00000000-0000-4000-e700-0000000000d1:2026-12-01', '{}', now() - interval '1 minute'),
  -- a key that holds no uuid, skipped without an error
  ('00000000-0000-4000-e700-0000000000a1', 'friend_request', 'not-a-uuid:2026-12-01', '{}', now() - interval '1 minute'),
  -- acceptance by A, told to E: friendship 994002 still accepted, sent
  ('00000000-0000-4000-e700-0000000000e1', 'friend_accepted', '994002', '{}', now() - interval '1 minute'),
  -- the friendship of this one is gone, skipped
  ('00000000-0000-4000-e700-0000000000e1', 'friend_accepted', '994999', '{}', now() - interval '1 minute'),
  -- the key is not an id, skipped without an error
  ('00000000-0000-4000-e700-0000000000e1', 'friend_accepted', 'abc', '{}', now() - interval '1 minute'),
  -- the friendship is accepted but not the one of this recipient, skipped
  ('00000000-0000-4000-e700-0000000000e1', 'friend_accepted', '994003', '{}', now() - interval '1 minute');
SET LOCAL ROLE service_role;
TRUNCATE claimed;
INSERT INTO claimed SELECT * FROM public.claim_notifications(100);
RESET ROLE;
SELECT pg_temp.expect_value('claim: friend_request and friend_accepted are rechecked against the friendship',
  $q$SELECT string_agg(split_part(dedupe_key, ':', 1) || ' ' || status::text, ',' ORDER BY type, dedupe_key)
     FROM public.notifications
     WHERE type IN ('friend_request', 'friend_accepted')$q$,
  '00000000-0000-4000-e700-0000000000b1 skipped,00000000-0000-4000-e700-0000000000c1 sending,00000000-0000-4000-e700-0000000000d1 skipped,not-a-uuid skipped,994002 sending,994003 skipped,994999 skipped,abc skipped');
UPDATE public.notifications SET status = 'sent' WHERE type IN ('friend_request', 'friend_accepted');

-- A friend_birthday row with no birthday (emptied, or malformed) is never
-- sent. One emptied while being sent: the in-flight finish returns false, the
-- row is not claimed again, its key stays held.
INSERT INTO public.profile_birthdays (profile_id, month, day) VALUES ('00000000-0000-4000-e700-0000000000c1', 12, 20);
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, send_after) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'friend_birthday', '00000000-0000-4000-e700-0000000000c1:inflight',
   jsonb_build_object('friend_id', '00000000-0000-4000-e700-0000000000c1', 'friend_pseudo', 'nd_c',
                      'birthday', public.paris_today() + 7), now() - interval '1 minute'),
  ('00000000-0000-4000-e700-0000000000a1', 'friend_birthday', 'bd-no-date',
   '{"friend_id": "00000000-0000-4000-e700-0000000000c1"}', now() - interval '1 minute');
SET LOCAL ROLE service_role;
TRUNCATE claimed;
INSERT INTO claimed SELECT * FROM public.claim_notifications(100);
RESET ROLE;
SELECT pg_temp.expect_value('friend_birthday: one with a date is claimed, one without is skipped',
  $q$SELECT string_agg(split_part(dedupe_key, ':', 2) || coalesce(nullif(dedupe_key, 'bd-no-date'), 'x') || ' ' || status::text, ',' ORDER BY dedupe_key)
     FROM public.notifications WHERE dedupe_key IN ('bd-no-date', '00000000-0000-4000-e700-0000000000c1:inflight')$q$,
  'inflight00000000-0000-4000-e700-0000000000c1:inflight sending,x skipped');
-- The friend corrects the birthday while the row is being sent.
UPDATE public.profile_birthdays SET day = 21 WHERE profile_id = '00000000-0000-4000-e700-0000000000c1';
SELECT pg_temp.expect_value('birthday changed in flight: the row is emptied and skipped, its key kept',
  $q$SELECT status::text || ' ' || (NOT data ? 'birthday')::text FROM public.notifications
     WHERE dedupe_key = '00000000-0000-4000-e700-0000000000c1:inflight'$q$, 'skipped true');
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_value('the in-flight finish (an error) matches nothing',
  $q$SELECT public.finish_notification(c.id, c.claimed_at, '{}', 'fcm 500')::text
     FROM claimed c JOIN public.notifications n ON n.id = c.id
     WHERE n.dedupe_key = '00000000-0000-4000-e700-0000000000c1:inflight'$q$, 'false');
TRUNCATE claimed;
INSERT INTO claimed SELECT * FROM public.claim_notifications(100);
RESET ROLE;
SELECT pg_temp.expect_count('the next claim does not return it', $q$SELECT count(*) FROM claimed$q$, 0);
SELECT pg_temp.expect_count('its key is still held',
  $q$SELECT count(*) FROM public.notifications
     WHERE dedupe_key = '00000000-0000-4000-e700-0000000000c1:inflight' AND status = 'skipped'$q$, 1);
DELETE FROM public.profile_birthdays WHERE profile_id = '00000000-0000-4000-e700-0000000000c1';

-- 6. Rights of the service role on device_tokens (send-push deletes the
-- tokens FCM refuses).
SET LOCAL ROLE service_role;
SELECT pg_temp.expect_count('service_role reads device_tokens',
  $q$SELECT count(*) FROM public.device_tokens WHERE token LIKE 'nd-%'$q$, 5);
DELETE FROM public.device_tokens WHERE token = 'nd-e-1';
SELECT pg_temp.expect_count('service_role deletes from device_tokens',
  $q$SELECT count(*) FROM public.device_tokens WHERE token = 'nd-e-1'$q$, 0);
RESET ROLE;

-- 7. The calls of send-push, with the Vault secrets of a project.
SELECT vault.create_secret('https://nd-project.example', 'project_url');
SELECT vault.create_secret('nd-push-secret', 'push_secret');

-- A call that fails (here a broken call_send_push, restored after) never
-- fails the insert: the cron sends the row.
CREATE TEMP TABLE saved_call AS
  SELECT pg_get_functiondef('public.call_send_push()'::regprocedure) AS def;
CREATE OR REPLACE FUNCTION public.call_send_push()
RETURNS bigint LANGUAGE plpgsql SET search_path = '' AS $$
BEGIN
  RAISE EXCEPTION 'broken call';
END $$;
INSERT INTO public.notifications (recipient_id, type, dedupe_key, data) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'trigger-broken', '{}');
SELECT pg_temp.expect_count('insert trigger: a failing call does not fail the insert',
  $q$SELECT count(*) FROM public.notifications WHERE dedupe_key = 'trigger-broken' AND status = 'pending'$q$, 1);
SELECT pg_temp.expect_count('insert trigger: a failing call queues nothing',
  $q$SELECT count(*) FROM net.http_request_queue$q$, 0);
DO $$
BEGIN
  EXECUTE (SELECT def FROM saved_call);
END $$;

INSERT INTO public.notifications (recipient_id, type, dedupe_key, data, send_after) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'trigger-later', '{}', now() + interval '10 minutes');
SELECT pg_temp.expect_count('insert trigger: a row for later calls nothing',
  $q$SELECT count(*) FROM net.http_request_queue$q$, 0);

INSERT INTO public.notifications (recipient_id, type, dedupe_key, data) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'trigger-1', '{}'),
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'trigger-2', '{}');
SELECT pg_temp.expect_count('insert trigger: one call to send-push per statement, with the secret',
  $q$SELECT count(*) FROM net.http_request_queue
     WHERE method = 'POST' AND url = 'https://nd-project.example/functions/v1/send-push'
       AND headers ->> 'x-cron-secret' = 'nd-push-secret'$q$, 1);

INSERT INTO public.notifications (recipient_id, type, dedupe_key, data) VALUES
  ('00000000-0000-4000-e700-0000000000a1', 'christmas_reminder', 'trigger-3', '{}');
SELECT pg_temp.expect_count('insert trigger: one call per transaction (sent after the commit)',
  $q$SELECT count(*) FROM net.http_request_queue$q$, 1);

-- The cron runs its command in its own transaction: run it here, the rows
-- above are claimable.
DO $$
BEGIN
  EXECUTE (SELECT command FROM cron.job WHERE jobname = 'send-push');
END $$;
SELECT pg_temp.expect_count('cron: calls send-push when a row is claimable',
  $q$SELECT count(*) FROM net.http_request_queue
     WHERE url = 'https://nd-project.example/functions/v1/send-push'
       AND headers ->> 'x-cron-secret' = 'nd-push-secret'$q$, 2);

UPDATE public.notifications SET status = 'sent' WHERE status IN ('pending', 'failed', 'sending');
DO $$
BEGIN
  EXECUTE (SELECT command FROM cron.job WHERE jobname = 'send-push');
END $$;
SELECT pg_temp.expect_count('cron: calls nothing when no row is claimable',
  $q$SELECT count(*) FROM net.http_request_queue$q$, 2);

-- 8. Jobs.
SELECT pg_temp.expect_count('cron jobs exist',
  $q$SELECT count(*) FROM cron.job
     WHERE (jobname = 'send-push' AND schedule = '* * * * *')
        OR jobname IN ('daily-notifications', 'purge-old-notifications')$q$, 3);

-- The pg_net call outlives a send-push run (30 s budget, rows in progress
-- included): 60 s.
SELECT pg_temp.expect_count('call_send_push waits 60 s, above the 30 s run budget of send-push',
  $q$SELECT count(*) FROM pg_proc
     WHERE oid = 'public.call_send_push()'::regprocedure
       AND prosrc LIKE '%timeout_milliseconds := 60000%'$q$, 1);

ROLLBACK;
