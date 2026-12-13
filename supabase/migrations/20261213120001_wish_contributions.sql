-- Group gift pledges (docs/superpowers/specs/2026-12-13-cadeau-commun-design.md).
--
-- A friend who could book a wish pledges an amount on a group gift instead
-- (wishs.funding_mode = 'group_gift', previous migration). Nothing is paid
-- through the app: like a booking, a pledge is a promise.
--
-- One row per user and wish; changing a pledge changes its amount. The amount
-- is in the currency of the wish (numeric, three decimals cover every currency
-- the app offers; the app rounds to the digits of the currency). The pledge
-- also states that currency, as the app showed it: an owner changing the
-- currency while a friend pledges (no pledge yet, so not locked) must not turn
-- 50 EUR into 50 USD ('group_gift_currency_changed').
--
-- Who writes (policies), on the model of wish_taken_by_user:
--   - a user pledges or changes their pledge when can_contribute_to_wish is
--     true: not the owner, not linked to the wishlist (collaborator or
--     invitee), a public wishlist neither closed nor archived, a group gift;
--   - they withdraw it at any time (DELETE), archived wishlist included,
--     until the owner has received the wish (guard_received_group_gift).
--
-- Who reads, and what:
--   - the rows (who pledged) follow the bookings (can_read_wish_bookings):
--     the readers of a public wishlist that is not theirs, the owner and the
--     collaborators when can_owner_see_taken_wish is on, and the pledger
--     their own row;
--   - the amount of a row, and its currency, are read by nobody through the
--     table: authenticated gets SELECT on every column but amount and
--     currency. A friend must not read the amount of another friend
--     (decision 3 of the spec), and the API is as open as the app. Supabase
--     Realtime sends a subscriber only the columns its role may select
--     (realtime.apply_rls, has_column_privilege), so realtime events carry
--     neither;
--   - totals come from get_group_gift_progress: the sum and the number of
--     pledgers for whoever reads the rows, the caller's own amount for the
--     caller. Accepted limit of decision 3 (total and names among friends):
--     with a single pledger, the total is their amount, and a reader who
--     compares the total before and after a realtime event of a named row
--     can work out that change. The app shows neither.
-- Consequence for the client: never select=* on this table (refused), and no
-- return=representation on an insert; list the columns.
--
-- Replica identity FULL, as for bookings: Realtime matches the app's filters
-- (wish_id, user_id) of a DELETE event on the old row, which it only has in
-- full with this setting. It does not leak the amount: on a table with RLS,
-- the old_record of a DELETE is cut to the primary key, and the record and
-- old_record of an UPDATE to the columns the role may select
-- (realtime.apply_rls). The primary key is an opaque uuid, as for bookings
-- (20261126100000): a DELETE event is not filtered by RLS.
--
-- Rules checked by triggers, under a FOR NO KEY UPDATE lock on the wish (same
-- reasoning as 20261018110000: concurrent pledges are serialized, and the
-- lock does not conflict with the KEY SHARE of the foreign key check):
--   - the sum of the pledges never exceeds the price of the wish
--     ('group_gift_over_target'). Lowering a pledge always passes this check
--     (the write policies still apply: on a closed, archived or private list
--     the pledger can only withdraw). The owner may still lower the price
--     below the sum: the app shows 100 %, new pledges are refused, nothing is
--     removed;
--   - nothing changes once the owner received the wish ('group_gift_received').
--     Marking a wish received takes the same lock (lock_wish_on_completion),
--     direct writes of the store versions included;
--   - the mode and the currency are re-read under the lock
--     ('group_gift_disabled', 'group_gift_currency_changed'): an owner
--     switching back to bookings or changing the currency at the same time is
--     serialized.
-- On wishs (check_wish_funding_change):
--   - a booked wish does not become a group gift ('wish_has_bookings');
--   - a group gift with pledges does not go back to bookings
--     ('group_gift_has_contributions') nor change its currency
--     ('group_gift_currency_locked': the amounts would change meaning).
--   Like wish_quantity_below_booked, these errors give no count and no name.
--   They tell an owner who hides the bookings that someone pledged: accepted.
--
-- Readers of other tables:
--   - has_booked_wish_in also counts a pledge, and can_read_wish reads the
--     wish of a pledge: they open the wishlist and the wish to the user who
--     pledged, so that they keep seeing the wish they pledged on if the list
--     becomes private, as a booker does;
--   - can_read_profile reads the profile of a pledger through a pledge the
--     caller may read, like a booker;
--   - can_read_completed_wish lets a pledger read whether the owner received
--     the wish, like a booker.

-- 1. Table.

CREATE TABLE IF NOT EXISTS public.wish_contributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  wish_id bigint NOT NULL REFERENCES public.wishs (id) ON UPDATE CASCADE ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE CASCADE,
  amount numeric(14, 3) NOT NULL CONSTRAINT wish_contributions_amount_positive CHECK (amount > 0),
  currency text NOT NULL CONSTRAINT wish_contributions_currency_format CHECK (currency ~ '^[A-Z]{3}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT wish_contributions_user_id_wish_id_key UNIQUE (user_id, wish_id)
);

-- Every foreign key has an index (supabase-tests/indexes.sql): user_id leads
-- the unique constraint, wish_id needs its own.
CREATE INDEX IF NOT EXISTS wish_contributions_wish_id_idx
  ON public.wish_contributions (wish_id);

ALTER TABLE public.wish_contributions REPLICA IDENTITY FULL;

CREATE OR REPLACE FUNCTION public.set_wish_contributions_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END $$;

REVOKE ALL ON FUNCTION public.set_wish_contributions_updated_at()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS set_wish_contributions_updated_at ON public.wish_contributions;
CREATE TRIGGER set_wish_contributions_updated_at
  BEFORE UPDATE ON public.wish_contributions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_wish_contributions_updated_at();

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'wish_contributions'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.wish_contributions;
  END IF;
END $$;

-- 2. Privileges. Nothing for anon. authenticated reads every column but
-- amount and currency, inserts a pledge, changes its amount, deletes it.

ALTER TABLE public.wish_contributions ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.wish_contributions FROM PUBLIC, anon, authenticated;
GRANT SELECT (id, wish_id, user_id, created_at, updated_at)
  ON public.wish_contributions TO authenticated;
GRANT INSERT (wish_id, user_id, amount, currency) ON public.wish_contributions TO authenticated;
GRANT UPDATE (amount) ON public.wish_contributions TO authenticated;
GRANT DELETE ON public.wish_contributions TO authenticated;

-- 3. Rule of the write policies. SECURITY INVOKER, like can_book_wish: it
-- runs as the pledger, who reads the wish (public wishlist).
CREATE OR REPLACE FUNCTION public.can_contribute_to_wish(p_wish_id bigint)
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
      AND w.funding_mode = 'group_gift'
  );
$$;

REVOKE ALL ON FUNCTION public.can_contribute_to_wish(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_contribute_to_wish(bigint) TO authenticated;

-- 4. Policies. One permissive policy per command (checked at the end).

DROP POLICY IF EXISTS "Users can read the contributions they may see" ON public.wish_contributions;
CREATE POLICY "Users can read the contributions they may see"
  ON public.wish_contributions
  FOR SELECT
  TO authenticated
  USING (
    user_id = (SELECT auth.uid())
    OR public.can_read_wish_bookings(wish_id)
  );

DROP POLICY IF EXISTS "Users can contribute to group gifts of other users" ON public.wish_contributions;
CREATE POLICY "Users can contribute to group gifts of other users"
  ON public.wish_contributions
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (SELECT auth.uid()) = user_id
    AND public.can_contribute_to_wish(wish_id)
  );

DROP POLICY IF EXISTS "Users can update their own contributions" ON public.wish_contributions;
CREATE POLICY "Users can update their own contributions"
  ON public.wish_contributions
  FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK (
    (SELECT auth.uid()) = user_id
    AND public.can_contribute_to_wish(wish_id)
  );

DROP POLICY IF EXISTS "Users can withdraw their own contributions" ON public.wish_contributions;
CREATE POLICY "Users can withdraw their own contributions"
  ON public.wish_contributions
  FOR DELETE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

-- 5. Received wish: the owner's own completion row (the app reads the same
-- row), as in check_wish_not_overbooked. Internal.
CREATE OR REPLACE FUNCTION public.is_wish_received_by_owner(p_wish_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_completed_wishs c
    JOIN public.wishs w ON w.id = c.wish_id
    JOIN public.wishlists wl ON wl.id = w.wishlist_id
    WHERE c.wish_id = p_wish_id
      AND c.user_id = wl.id_owner
      AND c.quantity > 0
  );
$$;

REVOKE ALL ON FUNCTION public.is_wish_received_by_owner(bigint)
  FROM PUBLIC, anon, authenticated;

-- 6. Target, mode and currency, checked after the write, under the lock of
-- the wish.
-- SECURITY DEFINER: it locks the wish (UPDATE is for members only) and sums
-- the pledges of every user.
CREATE OR REPLACE FUNCTION public.check_group_gift_contribution()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_price double precision;
  v_funding_mode public.wish_funding_mode;
  v_currency text;
  v_total numeric;
BEGIN
  -- A pledge lowered (or left as is) on the same wish can exceed nothing.
  IF TG_OP = 'UPDATE'
     AND NEW.wish_id = OLD.wish_id
     AND NEW.amount <= OLD.amount THEN
    RETURN NULL;
  END IF;

  -- Serializes the pledges of this wish, and the owner's changes of mode,
  -- currency or price, until the end of the transaction. A locking read
  -- returns the last committed version of the row.
  SELECT w.price, w.funding_mode, w.currency
  INTO v_price, v_funding_mode, v_currency
  FROM public.wishs w
  WHERE w.id = NEW.wish_id
  FOR NO KEY UPDATE;

  IF v_funding_mode IS DISTINCT FROM 'group_gift' THEN
    RAISE EXCEPTION 'group_gift_disabled'
      USING ERRCODE = 'check_violation',
            DETAIL = format('wish %s takes bookings, not contributions', NEW.wish_id);
  END IF;

  IF public.is_wish_received_by_owner(NEW.wish_id) THEN
    RAISE EXCEPTION 'group_gift_received'
      USING ERRCODE = 'check_violation',
            DETAIL = format('wish %s was received by its owner', NEW.wish_id);
  END IF;

  -- The currency cannot change once a pledge is committed: only the first
  -- pledge, or one made on a stale screen, can meet another currency.
  IF NEW.currency IS DISTINCT FROM v_currency THEN
    RAISE EXCEPTION 'group_gift_currency_changed'
      USING ERRCODE = 'check_violation',
            DETAIL = format('wish %s is in %s, not %s', NEW.wish_id, v_currency, NEW.currency);
  END IF;

  SELECT COALESCE(SUM(c.amount), 0) INTO v_total
  FROM public.wish_contributions c
  WHERE c.wish_id = NEW.wish_id;

  -- price is a double precision: compared at the scale of the amounts.
  IF v_total > round(v_price::numeric, 3) THEN
    RAISE EXCEPTION 'group_gift_over_target'
      USING ERRCODE = 'check_violation',
            DETAIL = format('wish %s: %s pledged for a target of %s',
                            NEW.wish_id, v_total, v_price);
  END IF;

  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.check_group_gift_contribution()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS check_group_gift_contribution ON public.wish_contributions;
CREATE TRIGGER check_group_gift_contribution
  AFTER INSERT OR UPDATE OF amount, wish_id, currency ON public.wish_contributions
  FOR EACH ROW
  EXECUTE FUNCTION public.check_group_gift_contribution();

-- 7. A received group gift is settled: its pledges are no longer changed or
-- withdrawn, as a booking confirmed received (guard_received_booking). A
-- cascade passes: the wish or the profile of the pledger is gone when the
-- cascade reaches the pledge. SECURITY DEFINER: the pledger may not read the
-- wish any more (RLS), which would look like a cascade.
CREATE OR REPLACE FUNCTION public.guard_received_group_gift()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.wishs w WHERE w.id = OLD.wish_id)
     AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = OLD.user_id)
     AND public.is_wish_received_by_owner(OLD.wish_id) THEN
    RAISE EXCEPTION 'group_gift_received' USING ERRCODE = 'check_violation';
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END $$;

REVOKE ALL ON FUNCTION public.guard_received_group_gift()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS guard_received_group_gift ON public.wish_contributions;
CREATE TRIGGER guard_received_group_gift
  BEFORE DELETE OR UPDATE ON public.wish_contributions
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_received_group_gift();

-- 7b. Marking a wish received takes the lock of the wish that the pledge and
-- booking triggers take before reading whether it was received: whichever goes
-- second sees the other. complete_wish already holds it; the direct writes
-- that store versions still make on a wishlist without collaborators did not.
-- SECURITY DEFINER: a locking read needs UPDATE on the wish.
CREATE OR REPLACE FUNCTION public.lock_wish_on_completion()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  PERFORM 1 FROM public.wishs w WHERE w.id = NEW.wish_id FOR NO KEY UPDATE;
  RETURN NEW;
END $$;

REVOKE ALL ON FUNCTION public.lock_wish_on_completion()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS lock_wish_on_completion ON public.user_completed_wishs;
CREATE TRIGGER lock_wish_on_completion
  BEFORE INSERT OR UPDATE OF quantity, wish_id ON public.user_completed_wishs
  FOR EACH ROW
  EXECUTE FUNCTION public.lock_wish_on_completion();

-- 8. Mode and currency of a wish against its bookings and pledges. The UPDATE
-- holds the FOR NO KEY UPDATE lock of the row that the booking and pledge
-- triggers take before reading the mode: whichever goes second sees the
-- other. SECURITY DEFINER: a member may not read the bookings nor the
-- pledges (can_owner_see_taken_wish).
CREATE OR REPLACE FUNCTION public.check_wish_funding_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.funding_mode = 'group_gift'
     AND OLD.funding_mode = 'booking'
     AND EXISTS (SELECT 1 FROM public.wish_taken_by_user t WHERE t.wish_id = NEW.id) THEN
    RAISE EXCEPTION 'wish_has_bookings' USING ERRCODE = 'check_violation';
  END IF;

  IF NEW.funding_mode = 'booking'
     AND OLD.funding_mode = 'group_gift'
     AND EXISTS (SELECT 1 FROM public.wish_contributions c WHERE c.wish_id = NEW.id) THEN
    RAISE EXCEPTION 'group_gift_has_contributions' USING ERRCODE = 'check_violation';
  END IF;

  IF NEW.currency IS DISTINCT FROM OLD.currency
     AND EXISTS (SELECT 1 FROM public.wish_contributions c WHERE c.wish_id = NEW.id) THEN
    RAISE EXCEPTION 'group_gift_currency_locked' USING ERRCODE = 'check_violation';
  END IF;

  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.check_wish_funding_change()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS check_wish_funding_change ON public.wishs;
CREATE TRIGGER check_wish_funding_change
  AFTER UPDATE OF funding_mode, currency ON public.wishs
  FOR EACH ROW
  WHEN (OLD.funding_mode IS DISTINCT FROM NEW.funding_mode
        OR OLD.currency IS DISTINCT FROM NEW.currency)
  EXECUTE FUNCTION public.check_wish_funding_change();

-- 9. Progress of group gifts, for the wishes the caller reads. The total and
-- the number of pledgers follow the rule of the rows (can_read_wish_bookings):
-- NULL for an owner who hides the bookings, an invitee, or a pledger of a
-- wishlist turned private. my_amount is the caller's own pledge, NULL if none.
-- Wishes that are not group gifts, or not readable, give no row.
CREATE OR REPLACE FUNCTION public.get_group_gift_progress(p_wish_ids bigint[])
RETURNS TABLE (wish_id bigint, contributed numeric, contributors integer, my_amount numeric)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    w.id,
    CASE WHEN public.can_read_wish_bookings(w.id) THEN COALESCE(agg.total, 0) END,
    CASE WHEN public.can_read_wish_bookings(w.id) THEN COALESCE(agg.pledgers, 0)::integer END,
    mine.amount
  FROM public.wishs w
  LEFT JOIN LATERAL (
    SELECT SUM(c.amount) AS total, COUNT(*) AS pledgers
    FROM public.wish_contributions c
    WHERE c.wish_id = w.id
  ) agg ON true
  LEFT JOIN public.wish_contributions mine
    ON mine.wish_id = w.id
   AND mine.user_id = (SELECT auth.uid())
  WHERE w.id = ANY (p_wish_ids)
    AND w.funding_mode = 'group_gift'
    AND public.can_read_wish(w.id, w.wishlist_id);
$$;

REVOKE ALL ON FUNCTION public.get_group_gift_progress(bigint[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_group_gift_progress(bigint[]) TO authenticated;

-- 10. A pledge opens the wishlist like a booking. Same signature, attributes
-- and privileges as in 20261012100000. Its callers (wishlists policy,
-- can_read_wish, can_read_profile, policy of wishlist_collaborators) now
-- treat a pledger as a booker.
CREATE OR REPLACE FUNCTION public.has_booked_wish_in(p_wishlist_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.wishs w
    JOIN public.wish_taken_by_user t ON t.wish_id = w.id
    WHERE w.wishlist_id = p_wishlist_id
      AND t.user_id = (SELECT auth.uid())
  )
  OR EXISTS (
    SELECT 1
    FROM public.wishs w
    JOIN public.wish_contributions c ON c.wish_id = w.id
    WHERE w.wishlist_id = p_wishlist_id
      AND c.user_id = (SELECT auth.uid())
  );
$$;

-- 10b. can_read_wish: same definition as 20261204140000, plus the pledger of
-- the wish (twin of the booking branch). It is the rule of the SELECT policy
-- of wishs and of get_group_gift_progress.
CREATE OR REPLACE FUNCTION public.can_read_wish(p_wish_id bigint, p_wishlist_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT public.is_own_or_public_wishlist(p_wishlist_id)
  OR EXISTS (
    SELECT 1
    FROM public.wish_taken_by_user t
    WHERE t.wish_id = p_wish_id
      AND t.user_id = (SELECT auth.uid())
  )
  OR EXISTS (
    SELECT 1
    FROM public.wish_contributions c
    WHERE c.wish_id = p_wish_id
      AND c.user_id = (SELECT auth.uid())
  )
  OR EXISTS (
    SELECT 1
    FROM public.user_completed_wishs c
    WHERE c.wish_id = p_wish_id
      AND c.user_id = (SELECT auth.uid())
  );
$$;

REVOKE ALL ON FUNCTION public.can_read_wish(bigint, bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_wish(bigint, bigint) TO authenticated;

-- 11. can_read_profile: same definition as 20261204140000, plus the pledgers
-- read through a pledge the caller may read (twin of the booking branch).
CREATE OR REPLACE FUNCTION public.can_read_profile(p_profile_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    p_profile_id = (SELECT auth.uid())
    -- No friendship gives NULL: coalesce keeps the result a plain boolean
    OR COALESCE(public.friendship_status_between((SELECT auth.uid()), p_profile_id) IN ('pending', 'accepted'), false)
    OR EXISTS (
      SELECT 1
      FROM public.wishlists wl
      WHERE wl.id_owner = p_profile_id
        AND public.can_read_wishlist(wl.id)
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishlist_collaborators c
      WHERE c.user_id = p_profile_id
        AND c.status = 'accepted'
        AND (
          public.is_own_or_public_wishlist(c.wishlist_id)
          OR public.has_booked_wish_in(c.wishlist_id)
        )
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishs w
      WHERE w.created_by = p_profile_id
        AND public.is_wishlist_member(w.wishlist_id)
    )
    OR EXISTS (
      SELECT 1
      FROM public.wish_taken_by_user t
      WHERE t.user_id = p_profile_id
        AND public.can_read_wish_bookings(t.wish_id)
    )
    OR EXISTS (
      SELECT 1
      FROM public.wish_contributions c
      WHERE c.user_id = p_profile_id
        AND public.can_read_wish_bookings(c.wish_id)
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishlist_collaborators mine
      JOIN public.wishlists wl ON wl.id = mine.wishlist_id
      WHERE mine.user_id = (SELECT auth.uid())
        AND (
          -- An invitee reads the owner only (20261204100000)
          wl.id_owner = p_profile_id
          OR (
            mine.status = 'accepted'
            AND EXISTS (
              SELECT 1
              FROM public.wishlist_collaborators other
              WHERE other.wishlist_id = mine.wishlist_id
                AND other.user_id = p_profile_id
            )
          )
        )
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishlist_collaborators c
      JOIN public.wishlists wl ON wl.id = c.wishlist_id
      WHERE c.user_id = p_profile_id
        AND wl.id_owner = (SELECT auth.uid())
    );
$$;

REVOKE ALL ON FUNCTION public.can_read_profile(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_profile(uuid) TO authenticated;

-- 12. can_read_completed_wish: same definition as 20261206120000, plus the
-- pledgers, who read whether the owner received the wish like a booker.
CREATE OR REPLACE FUNCTION public.can_read_completed_wish(
  p_wish_id bigint
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT COALESCE(
    (
      SELECT public.is_own_or_public_wishlist(w.wishlist_id)
        OR EXISTS (
          SELECT 1
          FROM public.wish_taken_by_user t
          WHERE t.wish_id = w.id
            AND t.user_id = (SELECT auth.uid())
        )
        OR EXISTS (
          SELECT 1
          FROM public.wish_contributions c
          WHERE c.wish_id = w.id
            AND c.user_id = (SELECT auth.uid())
        )
      FROM public.wishs w
      WHERE w.id = p_wish_id
    ),
    false
  );
$$;

REVOKE ALL ON FUNCTION public.can_read_completed_wish(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_completed_wish(bigint) TO authenticated;

-- 13. Permissive policies add up (OR): fail if any policy other than the ones
-- above is on the table, for instance one created by hand on a project.
DO $$
DECLARE
  extra text;
BEGIN
  SELECT string_agg(format('"%s" (%s)', policyname, cmd), ', ')
  INTO extra
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'wish_contributions'
    AND permissive = 'PERMISSIVE'
    AND policyname NOT IN (
      'Users can read the contributions they may see',
      'Users can contribute to group gifts of other users',
      'Users can update their own contributions',
      'Users can withdraw their own contributions'
    );

  IF extra IS NOT NULL THEN
    RAISE EXCEPTION 'Unexpected policies on wish_contributions: %', extra;
  END IF;
END $$;


-- Verification: tests in supabase-tests/group_gift.sql.
