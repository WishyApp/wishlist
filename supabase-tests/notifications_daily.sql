-- Rules of the daily notifications job (20261208100002_daily_notifications).
--
-- The job runs every hour and acts from 9:00 to 11:59 Paris only (winter and
-- summer time), so that a missed 9:00 run is made up for the same day.
-- own_birthday_reminder (30 days ahead) and christmas_reminder (25 November,
-- every profile with a device token) are tested after the friend_birthday cases.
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
SELECT pg_temp.expect_count('H row dated 2026-12-08, keyed by the full date',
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

-- 8 bis. own_birthday_reminder: 30 days ahead, to the person only, same
-- occurrence rule as friend_birthday. E is born on 31 December, no list.
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-e300-0000000000e1');
INSERT INTO public.profiles (id, pseudo) VALUES ('00000000-0000-4000-e300-0000000000e1', 'nd_e');
INSERT INTO public.profile_birthdays (profile_id, month, day) VALUES
  ('00000000-0000-4000-e300-0000000000e1', 12, 31);
INSERT INTO public.device_tokens (token, user_id, platform, locale)
VALUES ('tok-nd-e', '00000000-0000-4000-e300-0000000000e1', 'ios', 'fr');
SELECT pg_temp.expect_count('own_birthday_reminder 30 days ahead: one row (E)',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 08:00+00')$q$, 1);
SELECT pg_temp.expect_count('own_birthday_reminder: for E, has_wishlist false (JSON boolean), keyed by the full date',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000e1' AND type = 'own_birthday_reminder'
       AND data = '{"has_wishlist": false}'::jsonb
       AND jsonb_typeof(data -> 'has_wishlist') = 'boolean'
       AND dedupe_key = '2026-12-31' AND status = 'pending'$q$, 1);
SELECT pg_temp.expect_count('own_birthday_reminder: only E (B is 7 days away, not 30)',
  $q$SELECT count(*) FROM public.notifications WHERE type = 'own_birthday_reminder'$q$, 1);
SELECT pg_temp.expect_count('own_birthday_reminder: second run is a no-op',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 08:00+00')$q$, 0);
SELECT pg_temp.expect_count('own_birthday_reminder: nothing 29 or 31 days ahead',
  $q$SELECT public.enqueue_daily_notifications('2026-11-30 08:00+00')
     + public.enqueue_daily_notifications('2026-12-02 08:00+00')$q$, 0);
-- A birthday corrected: the reminder still to send goes, the corrected date
-- gets its own; one already sent stays, so a date put back is not sent twice.
UPDATE public.profile_birthdays SET day = 30 WHERE profile_id = '00000000-0000-4000-e300-0000000000e1';
SELECT pg_temp.expect_count('own_birthday_reminder: birthday changed, the pending reminder is deleted',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000e1' AND type = 'own_birthday_reminder'$q$, 0);
UPDATE public.profile_birthdays SET day = 31 WHERE profile_id = '00000000-0000-4000-e300-0000000000e1';
SELECT pg_temp.expect_count('own_birthday_reminder: birthday put back, the reminder is queued again',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 08:00+00')$q$, 1);
UPDATE public.notifications SET status = 'sent'
WHERE recipient_id = '00000000-0000-4000-e300-0000000000e1' AND type = 'own_birthday_reminder';
UPDATE public.profile_birthdays SET day = 30 WHERE profile_id = '00000000-0000-4000-e300-0000000000e1';
UPDATE public.profile_birthdays SET day = 31 WHERE profile_id = '00000000-0000-4000-e300-0000000000e1';
SELECT pg_temp.expect_count('own_birthday_reminder: a sent reminder stays, the date put back is not sent twice',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000e1' AND type = 'own_birthday_reminder' AND status = 'sent'$q$, 1);
SELECT pg_temp.expect_count('own_birthday_reminder: nothing queued again for the sent date',
  $q$SELECT public.enqueue_daily_notifications('2026-12-01 08:00+00')$q$, 0);
-- A corrected date gets its own row: 30 December reminded on 30 November.
UPDATE public.profile_birthdays SET day = 30 WHERE profile_id = '00000000-0000-4000-e300-0000000000e1';
SELECT pg_temp.expect_count('own_birthday_reminder: the corrected date is a new key',
  $q$SELECT public.enqueue_daily_notifications('2026-11-30 08:00+00')$q$, 1);
-- The birthday removed: the pending one goes, the sent one stays.
DELETE FROM public.profile_birthdays WHERE profile_id = '00000000-0000-4000-e300-0000000000e1';
SELECT pg_temp.expect_count('own_birthday_reminder: birthday removed, only the sent reminder is left',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000e1' AND type = 'own_birthday_reminder'
       AND dedupe_key = '2026-12-31' AND status = 'sent'$q$, 1);
SELECT pg_temp.expect_count('own_birthday_reminder: birthday removed, nothing else left',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000e1' AND type = 'own_birthday_reminder'$q$, 1);
INSERT INTO public.profile_birthdays (profile_id, month, day) VALUES ('00000000-0000-4000-e300-0000000000e1', 12, 31);

-- Across new year: from 5 December, 30 days ahead is 4 January (C), keyed by
-- the date of the occurrence (2027-01-04).
SELECT pg_temp.expect_count('own_birthday_reminder across new year: C told on 2026-12-05 for 2027-01-04',
  $q$SELECT public.enqueue_daily_notifications('2026-12-05 08:00+00')$q$, 1);
SELECT pg_temp.expect_count('own_birthday_reminder across new year: keyed 2027-01-04, has_wishlist true (C has a list)',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000c1' AND type = 'own_birthday_reminder'
       AND dedupe_key = '2027-01-04' AND data = '{"has_wishlist": true}'::jsonb$q$, 1);
-- 29 February: 28 February in a common year (told on 29 January), the 29th in
-- a leap year (told on 30 January).
SELECT pg_temp.expect_count('own_birthday_reminder 29 Feb, common year: G told on 2027-01-29',
  $q$SELECT public.enqueue_daily_notifications('2027-01-29 08:00+00')$q$, 1);
SELECT pg_temp.expect_count('own_birthday_reminder 29 Feb, leap year: nothing on 2028-01-29',
  $q$SELECT public.enqueue_daily_notifications('2028-01-29 08:00+00')$q$, 0);
SELECT pg_temp.expect_count('own_birthday_reminder 29 Feb, leap year: G told on 2028-01-30',
  $q$SELECT public.enqueue_daily_notifications('2028-01-30 08:00+00')$q$, 1);

-- 8 ter. has_wishlist, evaluated by christmas_reminder on 25 November 2026.
-- Owners of a list with a wish: B (990201), C (990208), F, G. Others:
--   M  accepted member of B's list           -> true
--   P  pending invitation on B's list        -> false
--   X  only an archived list with a wish     -> false
--   Y  only an empty list                    -> false
--   K  closed list, past end_date, a wish    -> true (both ignored)
--   Q  accepted member of an archived list   -> false
--   N  nothing at all                        -> false
INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-e300-0000000000a4'),
  ('00000000-0000-4000-e300-0000000000a5'),
  ('00000000-0000-4000-e300-0000000000a6'),
  ('00000000-0000-4000-e300-0000000000a7'),
  ('00000000-0000-4000-e300-0000000000a8'),
  ('00000000-0000-4000-e300-0000000000a9'),
  ('00000000-0000-4000-e300-0000000000aa');
INSERT INTO public.profiles (id, pseudo) VALUES
  ('00000000-0000-4000-e300-0000000000a4', 'nd_m'),
  ('00000000-0000-4000-e300-0000000000a5', 'nd_p'),
  ('00000000-0000-4000-e300-0000000000a6', 'nd_x'),
  ('00000000-0000-4000-e300-0000000000a7', 'nd_y'),
  ('00000000-0000-4000-e300-0000000000a8', 'nd_k'),
  ('00000000-0000-4000-e300-0000000000a9', 'nd_q'),
  ('00000000-0000-4000-e300-0000000000aa', 'nd_n');
INSERT INTO public.device_tokens (token, user_id, platform, locale)
SELECT 'tok-' || right(p.id::text, 4), p.id, 'ios', 'fr'
FROM public.profiles p WHERE p.pseudo IN ('nd_m', 'nd_p', 'nd_x', 'nd_y', 'nd_k', 'nd_q', 'nd_n');
-- Z has no device token: no Christmas reminder either.
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-e300-0000000000ab');
INSERT INTO public.profiles (id, pseudo) VALUES ('00000000-0000-4000-e300-0000000000ab', 'nd_z');
INSERT INTO public.wishlists (id, name, id_owner, color, updated_by, visibility, is_closed, end_date, deleted_at) VALUES
  (990209, 'X archived', '00000000-0000-4000-e300-0000000000a6', '#FFFFFF', '00000000-0000-4000-e300-0000000000a6', 'public', false, NULL, now()),
  (990210, 'Y empty', '00000000-0000-4000-e300-0000000000a7', '#FFFFFF', '00000000-0000-4000-e300-0000000000a7', 'public', false, NULL, NULL),
  (990211, 'K closed', '00000000-0000-4000-e300-0000000000a8', '#FFFFFF', '00000000-0000-4000-e300-0000000000a8', 'private', true, '2020-01-01', NULL);
INSERT INTO public.wishs (id, name, description, quantity, wishlist_id, updated_by) VALUES
  (992209, 'Wish', '', 1, 990209, '00000000-0000-4000-e300-0000000000a6'),
  (992211, 'Wish', '', 1, 990211, '00000000-0000-4000-e300-0000000000a8');
INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, status, responded_at) VALUES
  (990201, '00000000-0000-4000-e300-0000000000a4', 'accepted', now()),
  (990201, '00000000-0000-4000-e300-0000000000a5', 'pending', NULL),
  (990209, '00000000-0000-4000-e300-0000000000a9', 'accepted', now());

-- 8 quater. christmas_reminder: 25 November only, every profile.
SELECT pg_temp.expect_count('christmas_reminder: nothing on November 24',
  $q$SELECT public.enqueue_daily_notifications('2026-11-24 08:00+00')$q$, 0);
SELECT pg_temp.expect_count('christmas_reminder on November 25: one row per profile',
  $q$SELECT public.enqueue_daily_notifications('2026-11-25 08:00+00')
     - (SELECT count(*) FROM public.profiles p WHERE public.has_device_token(p.id))$q$, 0);
SELECT pg_temp.expect_count('christmas_reminder: no row for Z, who has no device token',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000ab'$q$, 0);
SELECT pg_temp.expect_count('christmas_reminder: every profile with a token has its row, keyed 2026',
  $q$SELECT count(*) FROM public.profiles p
     WHERE public.has_device_token(p.id) AND NOT EXISTS (SELECT 1 FROM public.notifications n
       WHERE n.recipient_id = p.id AND n.type = 'christmas_reminder' AND n.dedupe_key = '2026'
         AND n.status = 'pending' AND jsonb_typeof(n.data -> 'has_wishlist') = 'boolean')$q$, 0);
SELECT pg_temp.expect_count('has_wishlist true: owner (B), accepted member (M), closed list ignored (K)',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'christmas_reminder' AND data = '{"has_wishlist": true}'::jsonb
       AND recipient_id IN ('00000000-0000-4000-e300-0000000000b1',
         '00000000-0000-4000-e300-0000000000a4', '00000000-0000-4000-e300-0000000000a8')$q$, 3);
SELECT pg_temp.expect_count('has_wishlist false: pending invitation (P), archived (X), empty (Y), member of archived (Q), nothing (N)',
  $q$SELECT count(*) FROM public.notifications
     WHERE type = 'christmas_reminder' AND data = '{"has_wishlist": false}'::jsonb
       AND recipient_id IN ('00000000-0000-4000-e300-0000000000a5', '00000000-0000-4000-e300-0000000000a6',
         '00000000-0000-4000-e300-0000000000a7', '00000000-0000-4000-e300-0000000000a9',
         '00000000-0000-4000-e300-0000000000aa')$q$, 5);
SELECT pg_temp.expect_count('christmas_reminder: second run on November 25 is a no-op',
  $q$SELECT public.enqueue_daily_notifications('2026-11-25 08:00+00')$q$, 0);
SELECT pg_temp.expect_count('christmas_reminder: next year, same day, queues again (new key)',
  $q$SELECT public.enqueue_daily_notifications('2027-11-25 08:00+00')
     - (SELECT count(*) FROM public.profiles p WHERE public.has_device_token(p.id))$q$, 0);
SELECT pg_temp.expect_count('christmas_reminder: nothing outside 9:00-11:59 Paris on November 25 (12:00)',
  $q$SELECT public.enqueue_daily_notifications('2028-11-25 11:00+00')$q$, 0);
-- A missed 9:00 run: the 11:59 Paris run (10:59 UTC) of the same day makes up.
SELECT pg_temp.expect_count('christmas_reminder: 9:00 missed, 11:59 Paris queues it',
  $q$SELECT public.enqueue_daily_notifications('2028-11-25 10:59+00')
     - (SELECT count(*) FROM public.profiles p WHERE public.has_device_token(p.id))$q$, 0);
SELECT public.enqueue_daily_notifications('2030-12-01 09:15+00');
SELECT pg_temp.expect_count('own_birthday_reminder: 9:00 missed, the 10:15 Paris run queues it (E, 31 December)',
  $q$SELECT count(*) FROM public.notifications
     WHERE recipient_id = '00000000-0000-4000-e300-0000000000e1' AND type = 'own_birthday_reminder'
       AND dedupe_key = '2030-12-31'$q$, 1);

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
