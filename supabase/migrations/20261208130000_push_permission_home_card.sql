-- Home card "push permission": offers to turn the notifications on, while the
-- system permission was never asked (see the push
-- notifications design).
--
-- A computed card: the app builds it from the permission status, named after
-- the next friend birthday when one is known. It can be hidden for good.
-- Priority 13: right after a wishlist invitation (12), before the occasion
-- cards (after_party 15, receipt_request 16, onboarding 18, ...).
--
-- Same rule as the other seeds of home_cards: ON CONFLICT DO NOTHING, a value
-- changed by hand is never overwritten.

INSERT INTO public.home_cards (key, kind, priority, params) VALUES
  ('push_permission', 'computed', 13, '{}')
ON CONFLICT (key) DO NOTHING;
