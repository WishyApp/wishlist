-- Home card "private name": announces the private name (name for friends,
-- 20261213100000_profile_friend_names) and opens the screen to choose it.
--
-- A computed card: the app shows it to users who have no private name yet,
-- until params.last_day (a local calendar day, included; a value that is not a
-- valid day hides it); it goes away as soon as a name is saved. It can be
-- hidden for good. Moving
-- the end is a hand-made UPDATE of params (see docs/supabase-migrations.md,
-- "Cartes de l'accueil").
-- Priority 50: an announcement, after every card about an event (christmas
-- 40), before the stale lists (60).
--
-- Same rule as the other seeds of home_cards: ON CONFLICT DO NOTHING, a value
-- changed by hand is never overwritten.

INSERT INTO public.home_cards (key, kind, priority, params) VALUES
  ('private_name', 'computed', 50, '{"last_day": "2027-01-31"}')
ON CONFLICT (key) DO NOTHING;
