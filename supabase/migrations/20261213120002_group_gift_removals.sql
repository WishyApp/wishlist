-- A removed group gift alerts its pledgers like a removed wish alerts its
-- bookers (docs/superpowers/specs/2026-12-13-cadeau-commun-design.md).
--
-- 1. booked_wish_removals.kind: 'booking' (default: every existing row, and
--    the rows of the bookings) or 'contribution'. The app words the home card
--    after it. An app version that does not know the column shows the text of
--    a booking: accepted, the minimum version is raised at the release.
-- 2. record_booked_wish_removals also writes one row per pledge
--    (kind = 'contribution', quantity 1), with the same exclusions: event
--    over, after-the-party window (pledges made up to the party day), the
--    owner received the wish.
--    The trigger of wishs (record_booked_wish_removal_on_wish_delete)
--    short-circuits on the bookings: it now also looks for pledges. The
--    trigger of wishlists has no short-circuit.
-- 3. notify_booked_wish_removed skips the pledges: the push text speaks of a
--    booking. Pushes about pledges come with the V2 notifications.
--
-- Idempotent: ADD COLUMN IF NOT EXISTS, constraint added only if missing,
-- functions with CREATE OR REPLACE (same signatures, ACLs and triggers).

-- 1. Kind of a removal.

ALTER TABLE public.booked_wish_removals
  ADD COLUMN IF NOT EXISTS kind text NOT NULL DEFAULT 'booking';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'booked_wish_removals_kind_check'
      AND conrelid = 'public.booked_wish_removals'::regclass
  ) THEN
    ALTER TABLE public.booked_wish_removals
      ADD CONSTRAINT booked_wish_removals_kind_check
      CHECK (kind IN ('booking', 'contribution'));
  END IF;
END $$;

-- 2. record_booked_wish_removals: same definition as 20261206173000 for the
-- bookings, plus the pledges.
CREATE OR REPLACE FUNCTION public.record_booked_wish_removals(
  p_wish_ids bigint[],
  p_wishlist_id bigint
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_wishlist public.wishlists%ROWTYPE;
  v_today date;
  v_party date;
BEGIN
  -- Most deletions concern wishes nobody booked nor pledged on: nothing else
  -- to compute.
  IF NOT EXISTS (
    SELECT 1 FROM public.wish_taken_by_user t WHERE t.wish_id = ANY (p_wish_ids)
  ) AND NOT EXISTS (
    SELECT 1 FROM public.wish_contributions c WHERE c.wish_id = ANY (p_wish_ids)
  ) THEN
    RETURN;
  END IF;

  SELECT * INTO v_wishlist
  FROM public.wishlists wl
  WHERE wl.id = p_wishlist_id;

  IF NOT FOUND THEN
    RETURN;
  END IF;

  v_today := public.paris_today();

  -- The event of the list is over.
  IF v_wishlist.deleted_at IS NOT NULL
     OR v_wishlist.is_closed
     OR (v_wishlist.end_date AT TIME ZONE 'Europe/Paris')::date < v_today THEN
    RETURN;
  END IF;

  v_party := public.after_party_date(v_wishlist.id_owner, v_today);

  INSERT INTO public.booked_wish_removals
    (booker_id, owner_id, owner_pseudo, wish_id, wish_name, quantity, wishlist_name)
  SELECT t.user_id, v_wishlist.id_owner, COALESCE(owner.pseudo, ''), w.id, w.name,
         t.quantity, v_wishlist.name
  FROM public.wishs w
  JOIN public.wish_taken_by_user t ON t.wish_id = w.id
  -- Doubles the guard of the wishlists trigger on purpose (defence in depth):
  -- whatever the caller, no row is written for an owner who is gone.
  JOIN public.profiles owner ON owner.id = v_wishlist.id_owner
  WHERE w.id = ANY (p_wish_ids)
    AND t.user_id <> v_wishlist.id_owner
    -- Within the after-the-party window only the bookings made before the party
    -- are dropped: up to and including the party day (Paris day). A booking
    -- without date counts as before.
    AND (
      v_party IS NULL
      OR t.created_at IS NOT NULL
         AND (t.created_at AT TIME ZONE 'Europe/Paris')::date > v_party
    )
    -- The owner received less than the total booked: the bookers are alerted.
    AND (
      SELECT COALESCE(SUM(c.quantity), 0)
      FROM public.user_completed_wishs c
      WHERE c.wish_id = w.id
        AND c.user_id = v_wishlist.id_owner
    ) < (
      SELECT SUM(b.quantity)
      FROM public.wish_taken_by_user b
      WHERE b.wish_id = w.id
    )
    -- The owner confirmed receiving this booking (receipt_requests).
    AND NOT EXISTS (
      SELECT 1
      FROM public.receipt_requests r
      WHERE r.booker_id = t.user_id
        AND r.wish_id = w.id
        AND r.answer = 'received'
    );

  -- The pledges, with the same rules. A group gift has a quantity of 1: any
  -- received quantity of the owner settles it.
  INSERT INTO public.booked_wish_removals
    (booker_id, owner_id, owner_pseudo, wish_id, wish_name, quantity, wishlist_name, kind)
  SELECT c.user_id, v_wishlist.id_owner, COALESCE(owner.pseudo, ''), w.id, w.name,
         1, v_wishlist.name, 'contribution'
  FROM public.wishs w
  JOIN public.wish_contributions c ON c.wish_id = w.id
  JOIN public.profiles owner ON owner.id = v_wishlist.id_owner
  WHERE w.id = ANY (p_wish_ids)
    AND c.user_id <> v_wishlist.id_owner
    AND (
      v_party IS NULL
      OR (c.created_at AT TIME ZONE 'Europe/Paris')::date > v_party
    )
    AND NOT EXISTS (
      SELECT 1
      FROM public.user_completed_wishs uc
      WHERE uc.wish_id = w.id
        AND uc.user_id = v_wishlist.id_owner
        AND uc.quantity > 0
    );
END $$;

REVOKE ALL ON FUNCTION public.record_booked_wish_removals(bigint[], bigint)
  FROM PUBLIC, anon, authenticated;

-- Trigger function of wishs: same definition as 20261030100002, plus the
-- pledges in the short-circuit.
CREATE OR REPLACE FUNCTION public.record_booked_wish_removal_on_wish_delete()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- Short-circuit: nobody booked this wish nor pledged on it.
  IF NOT EXISTS (
    SELECT 1 FROM public.wish_taken_by_user t WHERE t.wish_id = OLD.id
  ) AND NOT EXISTS (
    SELECT 1 FROM public.wish_contributions c WHERE c.wish_id = OLD.id
  ) THEN
    RETURN OLD;
  END IF;

  -- The shared function does nothing when the wishlist is not visible (cascade).
  PERFORM public.record_booked_wish_removals(ARRAY[OLD.id], OLD.wishlist_id);

  RETURN OLD;
END $$;

-- 3. notify_booked_wish_removed: same definition as 20261208100001, without
-- the pledges.
CREATE OR REPLACE FUNCTION public.notify_booked_wish_removed()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.booker_id = auth.uid() OR NEW.kind <> 'booking' THEN
    RETURN NULL;
  END IF;

  PERFORM public.enqueue_notification(
    NEW.booker_id, 'booked_wish_removed', NEW.id::text,
    jsonb_build_object(
      'owner_id', NEW.owner_id,
      'owner_pseudo', NEW.owner_pseudo,
      'wish_name', NEW.wish_name,
      'wishlist_name', NEW.wishlist_name
    )
  );
  RETURN NULL;
END $$;


-- Verification: tests in supabase-tests/group_gift.sql.
