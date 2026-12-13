-- Group gift: a wish whose owner lets friends pledge amounts instead of
-- booking it (docs/superpowers/specs/2026-12-13-cadeau-commun-design.md).
--
-- This migration adds the mode of a wish and its rules on wishs. The pledges
-- themselves (wish_contributions) come in the next migration.
--
-- 1. wishs.funding_mode: 'booking' (default, every existing wish, and every
--    wish inserted by an app version that does not send the column) or
--    'group_gift'.
-- 2. wishs.pot_url: optional link to an external pot (Lydia, PayPal...). Kept
--    only on a group gift: switching the mode off clears it (the app sends
--    NULL, the constraint refuses anything else).
-- 3. Constraints of a group gift: a finite price of at least 0.001 (the
--    target, compared at the scale of the amounts; 'NaN' and 'Infinity' are
--    double precision values and would lift the cap), a quantity of 1. Names
--    are fixed: the app maps them.
-- 4. can_book_wish refuses a group gift. This is the guard for the app
--    versions in the stores, which show a group gift as a plain wish and
--    offer to book it: the insert is refused by RLS.
-- 5. check_wish_not_overbooked refuses a booking on a group gift too, after
--    locking the wish. The policy reads the mode in the snapshot of the
--    statement: an owner switching the mode at the same time would otherwise
--    leave a booking on a group gift. The trigger re-reads the mode under the
--    FOR NO KEY UPDATE lock, which the owner's UPDATE also holds (same
--    reasoning as 20261018110000). The reverse case (switching a booked wish
--    to a group gift) is refused by check_wish_funding_change, next migration.
--
-- Idempotent: the type and the constraints are created only if missing,
-- columns with ADD COLUMN IF NOT EXISTS, functions with CREATE OR REPLACE.

-- 1. Mode of a wish.

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'wish_funding_mode'
  ) THEN
    CREATE TYPE public.wish_funding_mode AS ENUM ('booking', 'group_gift');
  END IF;
END $$;

ALTER TABLE public.wishs
  ADD COLUMN IF NOT EXISTS funding_mode public.wish_funding_mode NOT NULL DEFAULT 'booking';

-- 2. Link to an external pot.

ALTER TABLE public.wishs
  ADD COLUMN IF NOT EXISTS pot_url text;

-- 3. Constraints. Every existing row is a 'booking' wish without pot_url: they
-- are validated at once.

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'wishs_group_gift_needs_price'
      AND conrelid = 'public.wishs'::regclass
  ) THEN
    ALTER TABLE public.wishs
      ADD CONSTRAINT wishs_group_gift_needs_price
      CHECK (funding_mode = 'booking'
             OR (price IS NOT NULL AND price >= 0.001 AND price < 'Infinity'));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'wishs_group_gift_single_quantity'
      AND conrelid = 'public.wishs'::regclass
  ) THEN
    ALTER TABLE public.wishs
      ADD CONSTRAINT wishs_group_gift_single_quantity
      CHECK (funding_mode = 'booking' OR quantity = 1);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'wishs_pot_url_only_group_gift'
      AND conrelid = 'public.wishs'::regclass
  ) THEN
    ALTER TABLE public.wishs
      ADD CONSTRAINT wishs_pot_url_only_group_gift
      CHECK (funding_mode = 'group_gift' OR pot_url IS NULL);
  END IF;

  -- Same limit as link_url (20261125100000). The _max_length suffix is mapped
  -- to inputTooLong by the app.
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'wishs_pot_url_max_length'
      AND conrelid = 'public.wishs'::regclass
  ) THEN
    ALTER TABLE public.wishs
      ADD CONSTRAINT wishs_pot_url_max_length
      CHECK (char_length(pot_url) <= 2048);
  END IF;
END $$;

-- 4. can_book_wish: same definition as 20261204100000, plus the mode.
-- SECURITY INVOKER: it runs in the INSERT and UPDATE policies of
-- wish_taken_by_user, as the booker.
CREATE OR REPLACE FUNCTION public.can_book_wish(p_wish_id bigint, p_quantity bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.wishs w
    JOIN public.wishlists wl ON wl.id = w.wishlist_id
    WHERE w.id = p_wish_id
      AND wl.id_owner <> (SELECT auth.uid())
      AND NOT public.is_linked_to_wishlist(wl.id)
      AND wl.visibility = 'public'
      AND NOT wl.is_closed
      AND wl.deleted_at IS NULL
      AND w.funding_mode = 'booking'
      AND p_quantity BETWEEN 1 AND w.quantity
  );
$$;

-- 5. check_wish_not_overbooked: same definition as 20261018140000, plus the
-- mode read under the lock ('wish_is_group_gift'). CREATE OR REPLACE keeps
-- its ACL (revoked from PUBLIC, anon and authenticated) and its trigger.
CREATE OR REPLACE FUNCTION public.check_wish_not_overbooked()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_wish_quantity bigint;
  v_funding_mode public.wish_funding_mode;
  v_booked bigint;
  v_received bigint;
  v_added bigint;
BEGIN
  -- A booking lowered (or left as is) on the same wish cannot over-book it.
  IF TG_OP = 'UPDATE'
     AND NEW.wish_id = OLD.wish_id
     AND NEW.quantity <= OLD.quantity THEN
    RETURN NULL;
  END IF;

  -- Serializes the bookings of this wish until the end of the transaction.
  -- A locking read returns the last committed version of the row: a mode
  -- switched while this booking waited is seen here.
  SELECT w.quantity, w.funding_mode INTO v_wish_quantity, v_funding_mode
  FROM public.wishs w
  WHERE w.id = NEW.wish_id
  FOR NO KEY UPDATE;

  IF v_funding_mode = 'group_gift' THEN
    RAISE EXCEPTION 'wish_is_group_gift'
      USING ERRCODE = 'check_violation',
            DETAIL = format('wish %s is a group gift: it takes contributions, not bookings',
                            NEW.wish_id);
  END IF;

  SELECT COALESCE(SUM(t.quantity), 0) INTO v_booked
  FROM public.wish_taken_by_user t
  WHERE t.wish_id = NEW.wish_id;

  -- Only the owner's completion counts (the app reads the same row). Rows of
  -- other users, possible before the insert policy of 20260516000000 and still
  -- updatable by their author, must not let them block the bookings.
  SELECT COALESCE(SUM(c.quantity), 0) INTO v_received
  FROM public.user_completed_wishs c
  JOIN public.wishs w ON w.id = c.wish_id
  JOIN public.wishlists wl ON wl.id = w.wishlist_id
  WHERE c.wish_id = NEW.wish_id
    AND c.user_id = wl.id_owner;

  -- Quantity added by this statement to the bookings of the wish (v_booked
  -- already contains it): the whole booking, or the increase on the same wish.
  v_added := NEW.quantity
             - CASE WHEN TG_OP = 'UPDATE' AND NEW.wish_id = OLD.wish_id
                    THEN OLD.quantity ELSE 0 END;

  -- GREATEST(booked before, received) + added = GREATEST(v_booked, received + added)
  IF GREATEST(v_booked, v_received + v_added) > v_wish_quantity THEN
    RAISE EXCEPTION 'wish_overbooked'
      USING ERRCODE = 'check_violation',
            DETAIL = format('wish %s: %s booked (including %s added), %s received, quantity of %s',
                            NEW.wish_id, v_booked, v_added, v_received, v_wish_quantity);
  END IF;

  RETURN NULL;
END $$;


-- Verification: tests in supabase-tests/group_gift.sql.
