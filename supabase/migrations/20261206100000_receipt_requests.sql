-- Let the person who booked a wish ask its owner to confirm they received it.
--
-- The flow:
--   1. From the booked wishes screen, the booker sends a request on a booking
--      they have not seen given yet (request_receipt_confirmation). Sending it
--      tells the owner who booked the wish, even on a wishlist where the owner
--      does not see the bookings (can_owner_see_taken_wish): the booker
--      chooses to, the app warns them first.
--   2. The owner sees a home card and a badge on the wish, and answers
--      (answer_receipt_request): "received" records the gift in
--      user_completed_wishs, in the same transaction; "not yet" only closes
--      the request.
--   3. The booker sees the answer on the booking; a "received" answer also
--      shows them a home card for a few days (home_cards.receipt_confirmed).
--      After "not yet", they may ask again once c_retry_after has passed
--      (see request_receipt_confirmation).
--   While the request waits, the booker may withdraw it
--   (cancel_receipt_request).
--
-- One row per booking: (booker_id, wish_id) is unique and is a foreign key to
-- the booking (wish_taken_by_user (user_id, wish_id)), ON DELETE CASCADE. The
-- request goes with the booking: a cancelled booking, a deleted wish or
-- wishlist, a deleted account (booker or owner) remove it. Asking again
-- reuses the row.
--
-- Whose gift was received: an answer "received" ties the receipt to this
-- booking. The app counts such a booking as given whatever the other bookings
-- of the wish (BookedWishWithDetails.isGiven), and
-- record_booked_wish_removals no longer alerts its booker when the owner
-- removes the wish (redefined below).
--
-- Received quantity: user_completed_wishs keeps one quantity per owner and
-- wish, with no link to the bookings. Answering "received" raises it to the
-- total booked quantity of the bookings confirmed by an answer "received",
-- capped at the quantity of the wish, and never lowers it: a quantity the
-- owner already ticked by hand may be the same gift, and adding the two would
-- mark the bookings of other people as given (a received quantity consumes the
-- bookings first, see 20261018140000_count_received_quantity_in_bookings).
-- completed_at and updated_at move only when the quantity grows.
--
-- The pseudos of both sides are copied into the row when the request is sent,
-- like owner_pseudo in booked_wish_removals: the owner may not be allowed to
-- read the profile of the booker (not friends, bookings hidden, see
-- can_read_profile). A missing pseudo is copied as an empty string.
--
-- Access: the booker and the owner read the row (SELECT policy). Nobody
-- writes to the table directly: the three functions below check who calls
-- them and set the times on the server. Realtime: published with REPLICA
-- IDENTITY FULL, so that the filtered channels of the app (booker_id or
-- owner_id) receive the updates and deletions; Realtime applies the SELECT
-- policy. The primary key is a random uuid: a DELETE event sent to a channel
-- says nothing about the row (see 20261126100000_opaque_booking_primary_keys).

-- 1. Table
CREATE TABLE IF NOT EXISTS public.receipt_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  booker_id uuid NOT NULL,
  -- Also a foreign key of its own: PostgREST embeds the wish from the request
  -- (the owner's list) only through a direct foreign key.
  wish_id bigint NOT NULL REFERENCES public.wishs (id) ON UPDATE CASCADE ON DELETE CASCADE,
  owner_id uuid NOT NULL REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE CASCADE,
  booker_pseudo text NOT NULL,
  owner_pseudo text NOT NULL,
  requested_at timestamptz NOT NULL DEFAULT now(),
  answer text,
  answered_at timestamptz,
  CONSTRAINT receipt_requests_booking_fkey
    FOREIGN KEY (booker_id, wish_id)
    REFERENCES public.wish_taken_by_user (user_id, wish_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT receipt_requests_booker_id_wish_id_key UNIQUE (booker_id, wish_id)
);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'receipt_requests_answer_check'
      AND conrelid = 'public.receipt_requests'::regclass
  ) THEN
    ALTER TABLE public.receipt_requests
      ADD CONSTRAINT receipt_requests_answer_check
      CHECK (answer IN ('received', 'not_received'));
  END IF;
  -- An answer always has its time, and the other way round.
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'receipt_requests_answer_pair'
      AND conrelid = 'public.receipt_requests'::regclass
  ) THEN
    ALTER TABLE public.receipt_requests
      ADD CONSTRAINT receipt_requests_answer_pair
      CHECK ((answer IS NULL) = (answered_at IS NULL));
  END IF;
END $$;

-- Every foreign key has an index (supabase-tests/indexes.sql): the unique
-- constraint covers (booker_id, wish_id), the ones below owner_id (the owner's
-- pending requests, and the cascade of an account deletion) and wish_id (the
-- cascade of a wish deletion, answer_receipt_request, the removals trigger).
CREATE INDEX IF NOT EXISTS receipt_requests_owner_id_idx
  ON public.receipt_requests (owner_id);
CREATE INDEX IF NOT EXISTS receipt_requests_wish_id_idx
  ON public.receipt_requests (wish_id);

ALTER TABLE public.receipt_requests REPLICA IDENTITY FULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'receipt_requests'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.receipt_requests;
  END IF;
END $$;

-- 2. Privileges and policy. Nothing for anon, authenticated only reads.
ALTER TABLE public.receipt_requests ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.receipt_requests FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.receipt_requests TO authenticated;

DROP POLICY IF EXISTS "Bookers and owners read their receipt requests" ON public.receipt_requests;
CREATE POLICY "Bookers and owners read their receipt requests"
  ON public.receipt_requests
  FOR SELECT
  TO authenticated
  USING (
    booker_id = (SELECT auth.uid())
    OR owner_id = (SELECT auth.uid())
  );

-- 3. Functions. Errors the app may meet carry a stable message (the key) and
-- ERRCODE check_violation, like wish_overbooked:
--   receipt_request_no_booking    the caller has no booking of the wish
--   receipt_request_own_wish      the wish is in a wishlist of the caller
--   receipt_request_already_given the gift is already recorded as received
--   receipt_request_too_soon      asked again too soon after "not yet"

-- Sends (or sends again) the request of the caller's booking of p_wish_id.
-- Returns the id of the request. A request still waiting is returned as is:
-- sending twice changes nothing.
CREATE OR REPLACE FUNCTION public.request_receipt_confirmation(p_wish_id bigint)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  -- After "not yet", the booker may ask again after this delay.
  c_retry_after CONSTANT interval := interval '3 days';
  v_user_id uuid := (SELECT auth.uid());
  v_owner_id uuid;
  v_wish_quantity bigint;
  v_received bigint;
  v_booked bigint;
  v_request public.receipt_requests%ROWTYPE;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Locks the booking: a cancellation waits for the request, or the request
  -- finds no booking.
  PERFORM 1
  FROM public.wish_taken_by_user t
  WHERE t.user_id = v_user_id
    AND t.wish_id = p_wish_id
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'receipt_request_no_booking' USING ERRCODE = 'check_violation';
  END IF;

  -- An archived wishlist no longer shows its wishes: same as no booking.
  SELECT wl.id_owner, w.quantity INTO v_owner_id, v_wish_quantity
  FROM public.wishs w
  JOIN public.wishlists wl ON wl.id = w.wishlist_id
  WHERE w.id = p_wish_id
    AND wl.deleted_at IS NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'receipt_request_no_booking' USING ERRCODE = 'check_violation';
  END IF;
  IF v_owner_id = v_user_id THEN
    RAISE EXCEPTION 'receipt_request_own_wish' USING ERRCODE = 'check_violation';
  END IF;

  SELECT * INTO v_request
  FROM public.receipt_requests r
  WHERE r.booker_id = v_user_id
    AND r.wish_id = p_wish_id;

  IF FOUND AND v_request.answer IS NULL THEN
    RETURN v_request.id;
  END IF;

  -- Given: confirmed by the owner, or the owner's received quantity covers
  -- every booking of the wish (BookedWishWithDetails.isGiven).
  SELECT COALESCE(SUM(c.quantity), 0) INTO v_received
  FROM public.user_completed_wishs c
  WHERE c.wish_id = p_wish_id
    AND c.user_id = v_owner_id;
  SELECT COALESCE(SUM(b.quantity), 0) INTO v_booked
  FROM public.wish_taken_by_user b
  WHERE b.wish_id = p_wish_id;
  IF v_request.answer = 'received' OR (v_received > 0 AND v_received >= v_booked) THEN
    RAISE EXCEPTION 'receipt_request_already_given' USING ERRCODE = 'check_violation';
  END IF;

  IF v_request.answer = 'not_received'
     AND v_request.answered_at > now() - c_retry_after THEN
    RAISE EXCEPTION 'receipt_request_too_soon' USING ERRCODE = 'check_violation';
  END IF;

  INSERT INTO public.receipt_requests
    (booker_id, wish_id, owner_id, booker_pseudo, owner_pseudo)
  SELECT v_user_id, p_wish_id, v_owner_id,
         COALESCE(booker.pseudo, ''), COALESCE(owner.pseudo, '')
  FROM public.profiles booker, public.profiles owner
  WHERE booker.id = v_user_id
    AND owner.id = v_owner_id
  ON CONFLICT (booker_id, wish_id) DO UPDATE
  SET owner_id = EXCLUDED.owner_id,
      booker_pseudo = EXCLUDED.booker_pseudo,
      owner_pseudo = EXCLUDED.owner_pseudo,
      requested_at = now(),
      answer = NULL,
      answered_at = NULL
  RETURNING id INTO v_request.id;

  RETURN v_request.id;
END $$;

REVOKE ALL ON FUNCTION public.request_receipt_confirmation(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.request_receipt_confirmation(bigint) TO authenticated;

-- Withdraws the caller's request on p_wish_id while it waits. An answered
-- request stays (the booker keeps seeing the answer). Nothing happens when
-- there is no such request.
CREATE OR REPLACE FUNCTION public.cancel_receipt_request(p_wish_id bigint)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = 'insufficient_privilege';
  END IF;

  DELETE FROM public.receipt_requests r
  WHERE r.booker_id = (SELECT auth.uid())
    AND r.wish_id = p_wish_id
    AND r.answer IS NULL;
END $$;

REVOKE ALL ON FUNCTION public.cancel_receipt_request(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cancel_receipt_request(bigint) TO authenticated;

-- The owner answers the request p_id. Returns false when there was nothing to
-- answer: not a request of the caller, withdrawn, or answered already (from
-- another device); the app then just reloads.
-- p_received records the gift in user_completed_wishs (rule of the header).
CREATE OR REPLACE FUNCTION public.answer_receipt_request(p_id uuid, p_received boolean)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid := (SELECT auth.uid());
  v_request public.receipt_requests%ROWTYPE;
  v_wish public.wishs%ROWTYPE;
  v_confirmed bigint;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF p_received IS NULL THEN
    RAISE EXCEPTION 'p_received is required' USING ERRCODE = 'null_value_not_allowed';
  END IF;

  SELECT * INTO v_request
  FROM public.receipt_requests r
  WHERE r.id = p_id
    AND r.owner_id = v_user_id
    AND r.answer IS NULL
  FOR UPDATE;
  IF NOT FOUND THEN
    RETURN false;
  END IF;

  -- The wish is still in a wishlist of the caller (owner_id was copied when
  -- the request was sent).
  SELECT w.* INTO v_wish
  FROM public.wishs w
  JOIN public.wishlists wl ON wl.id = w.wishlist_id
  WHERE w.id = v_request.wish_id
    AND wl.id_owner = v_user_id
  FOR NO KEY UPDATE OF w;
  IF NOT FOUND THEN
    RETURN false;
  END IF;

  UPDATE public.receipt_requests r
  SET answer = CASE WHEN p_received THEN 'received' ELSE 'not_received' END,
      answered_at = now()
  WHERE r.id = p_id;

  IF NOT p_received THEN
    RETURN true;
  END IF;

  SELECT COALESCE(SUM(b.quantity), 0) INTO v_confirmed
  FROM public.receipt_requests r
  JOIN public.wish_taken_by_user b
    ON b.user_id = r.booker_id AND b.wish_id = r.wish_id
  WHERE r.wish_id = v_wish.id
    AND r.answer = 'received';
  v_confirmed := LEAST(v_confirmed, v_wish.quantity);

  INSERT INTO public.user_completed_wishs AS c
    (user_id, wish_id, from_wishlist_id, quantity)
  VALUES (v_user_id, v_wish.id, v_wish.wishlist_id, v_confirmed)
  ON CONFLICT (user_id, wish_id) DO UPDATE
  SET quantity = EXCLUDED.quantity,
      completed_at = GREATEST(c.completed_at, public.paris_today())
  WHERE c.quantity < EXCLUDED.quantity;

  RETURN true;
END $$;

REVOKE ALL ON FUNCTION public.answer_receipt_request(uuid, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.answer_receipt_request(uuid, boolean) TO authenticated;

-- 4. record_booked_wish_removals (20261030100002_booked_wish_removals): same
-- definition, plus one exclusion. A booking whose request the owner answered
-- "received" was given: removing the wish afterwards alerts nobody about it.
-- The triggers are BEFORE DELETE, the requests are still there when it runs.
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
  -- Most deletions concern wishes nobody booked: nothing else to compute.
  IF NOT EXISTS (
    SELECT 1 FROM public.wish_taken_by_user t WHERE t.wish_id = ANY (p_wish_ids)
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
END $$;

REVOKE ALL ON FUNCTION public.record_booked_wish_removals(bigint[], bigint)
  FROM PUBLIC, anon, authenticated;

-- 5. Home cards (seeds, never overwritten, see 20261030100000_home_cards):
--   receipt_request    the owner is asked to confirm, as long as the request
--                      waits. Right after after_party (15): both ask the owner
--                      to tick what they received.
--   receipt_confirmed  the booker learns the owner received their gift, for
--                      `days` days after the answer. Next to friend_accepted.
INSERT INTO public.home_cards (key, kind, priority, params) VALUES
  ('receipt_request', 'computed', 16, '{}'),
  ('receipt_confirmed', 'computed', 36, '{"days": 7}')
ON CONFLICT (key) DO NOTHING;

-- Verification: tests in supabase-tests/receipt_requests.sql.
-- Pending requests per owner:
--   SELECT owner_id, count(*) FROM public.receipt_requests
--    WHERE answer IS NULL GROUP BY owner_id;
