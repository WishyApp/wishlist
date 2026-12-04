-- Home card "wishlist invitation": an invitation to a collaborative wishlist
-- waiting for the user's answer (20261204100000_wishlist_collaborators), in
-- the stack of the home cards like the other alerts.
--
-- A computed card: the app builds one card per pending invitation, with
-- "Join" and "Decline". It cannot be swiped away: an invitation has no other
-- place in the app, it would be lost unanswered. Priority 12: right after the
-- birthday of a friend today, before everything else (someone is waiting).
--
-- Same rule as the other seeds of home_cards: ON CONFLICT DO NOTHING, a value
-- changed by hand is never overwritten.

INSERT INTO public.home_cards (key, kind, priority, params) VALUES
  ('wishlist_invitation', 'computed', 12, '{}')
ON CONFLICT (key) DO NOTHING;
