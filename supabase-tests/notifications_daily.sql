-- Rules of the daily notifications job (20261208100002_daily_notifications).
--
-- The job runs every hour and acts from 9:00 to 11:59 Paris only (winter and
-- summer time), so that a missed 9:00 run is made up for the same day.
-- friend_birthday: 7 days ahead, to accepted friends, if the birthday person
-- has an active list their friends can read. Dates are passed as p_now, never
-- read from now().
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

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

-- Fixtures. B is born on 8 December, with an active list. A is an accepted
-- friend of B (B asked), C a pending one, D a stranger.
-- F is born on 8 July. G is born on 29 February, friend of A, active list.
-- H is born on 8 December, friend of A, but has no active list yet.
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-e300-0000000000a1'),
  ('00000000-0000-4000-e300-0000000000b1'),
  ('00000000-0000-4000-e300-0000000000c1'),
  ('00000000-0000-4000-e300-0000000000d1'),
  ('00000000-0000-4000-e300-0000000000f1'),
  ('00000000-0000-4000-e300-0000000000a2'),
  ('00000000-0000-4000-e300-0000000000a3');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e300-0000000000a1', 'nd_a'),
  ('00000000-0000-4000-e300-0000000000b1', 'nd_b'),
  ('00000000-0000-4000-e300-0000000000c1', 'nd_c'),
  ('00000000-0000-4000-e300-0000000000d1', 'nd_d'),
  ('00000000-0000-4000-e300-0000000000f1', 'nd_f'),
  ('00000000-0000-4000-e300-0000000000a2', 'nd_g'),
  ('00000000-0000-4000-e300-0000000000a3', 'nd_h');
INSERT INTO public.profile_birthdays (profile_id, month, day) VALUES
  ('00000000-0000-4000-e300-0000000000b1', 12, 8),
  ('00000000-0000-4000-e300-0000000000f1', 7, 8),
  ('00000000-0000-4000-e300-0000000000a2', 2, 29),
  ('00000000-0000-4000-e300-0000000000a3', 12, 8);
-- A is the receiver of B, F, G, H (accepted); C is pending towards B.
INSERT INTO public.friendships (requester_id, receiver_id, status) VALUES
  ('00000000-0000-4000-e300-0000000000b1', '00000000-0000-4000-e300-0000000000a1', 'accepted'),
  ('00000000-0000-4000-e300-0000000000a1', '00000000-0000-4000-e300-0000000000f1', 'accepted'),
  ('00000000-0000-4000-e300-0000000000a2', '00000000-0000-4000-e300-0000000000a1', 'accepted'),
  ('00000000-0000-4000-e300-0000000000a3', '00000000-0000-4000-e300-0000000000a1', 'accepted'),
  ('00000000-0000-4000-e300-0000000000c1', '00000000-0000-4000-e300-0000000000b1', 'pending');
-- Everybody registered a device but D (see the section "no device token").
INSERT INTO public.device_tokens (token, user_id, platform, locale)
SELECT 'tok-' || right(p.id::text, 4), p.id, 'ios', 'fr'
FROM public.profiles p WHERE p.pseudo LIKE 'nd\_%' AND p.pseudo <> 'nd_d';
-- Active lists for B, F, G (a wish each). H has a closed list, then an
-- archived one, then a private one, then an empty one (see below).
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility, is_closed, deleted_at) VALUES
  (990201, 'B list', '00000000-0000-4000-e300-0000000000b1', '#FFFFFF', '00000000-0000-4000-e300-0000000000b1', 'public', false, NULL),
  (990202, 'F list', '00000000-0000-4000-e300-0000000000f1', '#FFFFFF', '00000000-0000-4000-e300-0000000000f1', 'public', false, NULL),
  (990203, 'G list', '00000000-0000-4000-e300-0000000000a2', '#FFFFFF', '00000000-0000-4000-e300-0000000000a2', 'public', false, NULL),
  (990204, 'H closed', '00000000-0000-4000-e300-0000000000a3', '#FFFFFF', '00000000-0000-4000-e300-0000000000a3', 'public', true, NULL),
  (990205, 'H archived', '00000000-0000-4000-e300-0000000000a3', '#FFFFFF', '00000000-0000-4000-e300-0000000000a3', 'public', false, now()),
  (990206, 'H private', '00000000-0000-4000-e300-0000000000a3', '#FFFFFF', '00000000-0000-4000-e300-0000000000a3', 'private', false, NULL),
  (990207, 'H empty', '00000000-0000-4000-e300-0000000000a3', '#FFFFFF', '00000000-0000-4000-e300-0000000000a3', 'public', false, NULL);
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by)
SELECT 992000 + l.id - 990200, 'Wish', '', 1, l.id, l.id_owner
FROM public.wishlists l WHERE l.id BETWEEN 990201 AND 990206;

-- 1. Nothing outside 9:00-11:59 Paris (8:59 and 12:00 Paris).
SELECT pg_temp.expect_count('nothing at 8:59 Paris (winter)',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 07:59+00')$q$, 0);
SELECT pg_temp.expect_count('nothing at 8:00 Paris (summer)',
  $q$SELECT public.enqueue_daily_notifications('2026-07-01 06:00+00')$q$, 0);
SELECT pg_temp.expect_count('nothing at 12:00 Paris (winter)',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 11:00+00')$q$, 0);
SELECT pg_temp.expect_count('nothing at 12:00 Paris (summer)',
  $q$SELECT public.enqueue_daily_notifications('2026-07-01 10:00+00')$q$, 0);
SELECT pg_temp.expect_count('no row after the idle calls',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'friend_birthday'$q$, 0);

-- 2. friend_birthday, 7 days ahead, winter (9:00 Paris = 08:00 UTC): B only.
SELECT pg_temp.expect_count('9:00 Paris in winter acts: one row (B for A)',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 08:00+00')$q$, 1);
SELECT pg_temp.expect_count('friend_birthday: one row for A, with the data of the contract',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000a1' AND type = 'friend_birthday'
       AND data = jsonb_build_object(
         'friend_id', '00000000-0000-4000-e300-0000000000b1',
         'friend_pseudo', 'nd_b', 'birthday', '2026-12-08')
       AND dedupe_key = '00000000-0000-4000-e300-0000000000b1:2026-12-08'
       AND status = 'pending'$q$, 1);
SELECT pg_temp.expect_count('friend_birthday: nothing for B, C (pending), D (stranger)',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'friend_birthday'
       AND recipient_id IN ('00000000-0000-4000-e300-0000000000b1',
       '00000000-0000-4000-e300-0000000000c1', '00000000-0000-4000-e300-0000000000d1')$q$, 0);
-- F and G are friends of A, but their birthdays are not 7 days away.
SELECT pg_temp.expect_count('friend_birthday: the only row so far',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'friend_birthday'$q$, 1);

-- 3. Second run is a no-op.
SELECT pg_temp.expect_count('second run inserts nothing',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 08:00+00')$q$, 0);
SELECT pg_temp.expect_count('second run: still one row',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'friend_birthday'$q$, 1);
-- Later the same Paris day (still 9:xx): no duplicate either.
SELECT pg_temp.expect_count('same hour a bit later: still nothing new',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 08:30+00')$q$, 0);

-- 4. Summer: 9:00 Paris = 07:00 UTC. F's birthday is 8 July.
-- 9:00 Paris was missed: the run of 11:59 Paris (09:59 UTC) makes up for it.
SELECT pg_temp.expect_count('summer, 9:00 run missed: 11:59 Paris still queues one row (F for A)',
  $q$SELECT public.enqueue_daily_notifications('2026-07-01 09:59+00')$q$, 1);
SELECT pg_temp.expect_count('summer, the 9:00 run after the catch-up inserts nothing',
  $q$SELECT public.enqueue_daily_notifications('2026-07-01 07:00+00')$q$, 0);
SELECT pg_temp.expect_count('summer friend_birthday: A told about F, dated 2026-07-08',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000a1' AND type = 'friend_birthday'
       AND data ->> 'birthday' = '2026-07-08'
       AND dedupe_key = '00000000-0000-4000-e300-0000000000f1:2026-07-08'$q$, 1);

-- 5. Only exactly 7 days ahead counts: 6 and 8 days before the 8th: nothing.
SELECT pg_temp.expect_count('not 7 days ahead: nothing (6 days)',
  $q$SELECT public.enqueue_daily_notifications('2026-12-02 08:00+00')$q$, 0);
SELECT pg_temp.expect_count('not 7 days ahead: nothing (8 days)',
  $q$SELECT public.enqueue_daily_notifications('2026-11-30 08:00+00')$q$, 0);

-- 6. A list readable by friends is required: H has a closed, an archived, a
-- private list, and an empty public one: no row for H's birthday.
SELECT pg_temp.expect_count('no active list (closed, archived, private, empty): nothing for H',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'friend_birthday'
       AND data ->> 'friend_id' = '00000000-0000-4000-e300-0000000000a3'$q$, 0);
-- With a public, open list and a wish, H counts (guards the test above).
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (992207, 'Wish', '', 1, 990207, '00000000-0000-4000-e300-0000000000a3');
SELECT pg_temp.expect_count('an active list makes H count (B is already queued: only H is new)',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 08:00+00')$q$, 1);
SELECT pg_temp.expect_count('H row dated 2026-12-08, keyed by the date',
  $q$SELECT count(*) FROM public.notifications
     WHERE data ->> 'friend_id' = '00000000-0000-4000-e300-0000000000a3'
       AND dedupe_key = '00000000-0000-4000-e300-0000000000a3:2026-12-08'$q$, 1);

-- 7. 29 February, rule of Birthday.upcomingIn: celebrated on 28 February in a
-- common year, on the 29th in a leap year. G's list is active.
SELECT pg_temp.expect_count('29 Feb in a common year: told 7 days before 28 Feb (2027-02-21)',
  $q$SELECT public.enqueue_daily_notifications('2027-02-21 08:00+00')$q$, 1);
SELECT pg_temp.expect_count('29 Feb common year: birthday dated 2027-02-28',
  $q$SELECT count(*) FROM public.notifications
     WHERE data ->> 'friend_id' = '00000000-0000-4000-e300-0000000000a2'
       AND data ->> 'birthday' = '2027-02-28'$q$, 1);
SELECT pg_temp.expect_count('29 Feb common year: nothing 7 days before 1 Mar',
  $q$SELECT public.enqueue_daily_notifications('2027-02-22 08:00+00')$q$, 0);
SELECT pg_temp.expect_count('29 Feb in a leap year: told on 2028-02-22',
  $q$SELECT public.enqueue_daily_notifications('2028-02-22 08:00+00')$q$, 1);
SELECT pg_temp.expect_count('29 Feb leap year: birthday dated 2028-02-29',
  $q$SELECT count(*) FROM public.notifications
     WHERE data ->> 'friend_id' = '00000000-0000-4000-e300-0000000000a2'
       AND data ->> 'birthday' = '2028-02-29'$q$, 1);
SELECT pg_temp.expect_count('29 Feb leap year: nothing on 2028-02-21 (28 Feb is not the day)',
  $q$SELECT public.enqueue_daily_notifications('2028-02-21 08:00+00')$q$, 0);

-- 8. Birthday early next year: from 28 Dec, 7 days ahead is 4 Jan.
INSERT INTO public.profile_birthdays (profile_id, month, day) VALUES
  ('00000000-0000-4000-e300-0000000000c1', 1, 4)
ON CONFLICT DO NOTHING;
INSERT INTO public.friendships (requester_id, receiver_id, status) VALUES
  ('00000000-0000-4000-e300-0000000000c1', '00000000-0000-4000-e300-0000000000a1', 'accepted'),
  ('00000000-0000-4000-e300-0000000000c1', '00000000-0000-4000-e300-0000000000d1', 'accepted');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility) VALUES
  (990208, 'C list', '00000000-0000-4000-e300-0000000000c1', '#FFFFFF', '00000000-0000-4000-e300-0000000000c1', 'public');
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (992208, 'Wish', '', 1, 990208, '00000000-0000-4000-e300-0000000000c1');
SELECT pg_temp.expect_count('birthday across new year: told on 2026-12-28 for 2027-01-04',
  $q$SELECT public.enqueue_daily_notifications('2026-12-28 08:00+00')$q$, 1);
SELECT pg_temp.expect_count('across new year: dated 2027-01-04, keyed by the date',
  $q$SELECT count(*) FROM public.notifications
     WHERE data ->> 'birthday' = '2027-01-04'
       AND dedupe_key = '00000000-0000-4000-e300-0000000000c1:2027-01-04'$q$, 1);

-- D is a friend of C but registered no device: nothing is queued for D.
SELECT pg_temp.expect_count('no device token, no row: nothing for D',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000d1'$q$, 0);
INSERT INTO public.device_tokens (token, user_id, platform, locale)
VALUES ('tok-nd-d', '00000000-0000-4000-e300-0000000000d1', 'android', 'en');
-- Same day, D has registered since (the birthday is 7 days ahead until the
-- 11:59 run): the next run queues it.
SELECT pg_temp.expect_count('a device registered later: the next run queues D',
  $q$SELECT public.enqueue_daily_notifications('2026-12-28 09:00+00')$q$, 1);

-- 8 ter. A corrected birthday reaches the friends (the key holds the date);
-- one changed and put back does not send twice.
UPDATE public.notifications SET status = 'sent'
WHERE type = 'friend_birthday' AND dedupe_key = '00000000-0000-4000-e300-0000000000a3:2026-12-08';
UPDATE public.profile_birthdays SET day = 9 WHERE profile_id = '00000000-0000-4000-e300-0000000000a3';
SELECT pg_temp.expect_count('birthday corrected to 9 December: A is told, under the new date',
  $q$SELECT public.enqueue_daily_notifications('2026-12-02 08:00+00')$q$, 1);
SELECT pg_temp.expect_count('corrected birthday: keyed by the new date, the sent copy emptied and kept',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'friend_birthday' AND data ->> 'friend_id' = '00000000-0000-4000-e300-0000000000a3'
       AND ((dedupe_key = '00000000-0000-4000-e300-0000000000a3:2026-12-09' AND status = 'pending')
         OR (dedupe_key = '00000000-0000-4000-e300-0000000000a3:2026-12-08' AND status = 'sent'
             AND NOT data ? 'birthday'))$q$, 2);
UPDATE public.profile_birthdays SET day = 8 WHERE profile_id = '00000000-0000-4000-e300-0000000000a3';
SELECT pg_temp.expect_count('birthday put back to 8 December: not sent twice',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 08:00+00')$q$, 0);

-- 9. Cron job, scheduled once, hourly.
SELECT pg_temp.expect_count('cron job daily-notifications, hourly',
  $q$SELECT count(*) FROM cron.job
     WHERE jobname = 'daily-notifications' AND schedule = '0 * * * *'
       AND command LIKE '%enqueue_daily_notifications()%'$q$, 1);

-- 10. Internal: clients cannot call it.
SET LOCAL ROLE authenticated;
DO $$
BEGIN
  PERFORM public.enqueue_daily_notifications();
  RAISE EXCEPTION 'FAIL authenticated can call enqueue_daily_notifications';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'ok   enqueue_daily_notifications denied to authenticated';
END $$;
RESET ROLE;

ROLLBACK;
