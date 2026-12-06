-- A change of the day only leaves the quantities of a received wish alone.
--
-- Fixes update_completed_wish of 20261204130000_shared_completed_wishes,
-- already applied on dev: LEAST and GREATEST ignore a NULL, so with
-- p_quantity NULL (what the app sends to change the day only) the user's row
-- took the quantity of the wish, and the other rows grew by the difference.
-- A wish of quantity 3 received once by the owner and a member became fully
-- received when the member changed its day.
--
-- Same function otherwise; its privileges are unchanged (CREATE OR REPLACE
-- keeps them).

CREATE OR REPLACE FUNCTION public.update_completed_wish(
  p_wish_id bigint,
  p_quantity bigint DEFAULT NULL,
  p_completed_at date DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_scope record;
  v_quantity bigint;
  v_delta bigint;
  v_wish_quantity bigint;
BEGIN
  IF p_quantity IS NOT NULL AND p_quantity < 1 THEN
    RAISE EXCEPTION 'The received quantity must be at least 1';
  END IF;

  -- Locked before the rows are read, as in complete_wish: two changes of the
  -- same wish at once apply one after the other, each from fresh rows
  SELECT w.quantity INTO v_wish_quantity
  FROM public.wishs w WHERE w.id = p_wish_id
  FOR NO KEY UPDATE;

  SELECT * INTO v_scope FROM public.completed_wish_scope(p_wish_id);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Completed wish not found for current user';
  END IF;

  -- The user's own row is capped like the others: at most the quantity of
  -- the wish (or what it already has, above it). Without a quantity (a change
  -- of day only), it keeps its quantity: LEAST ignores a NULL, and would give
  -- the cap.
  v_quantity := CASE
    WHEN p_quantity IS NULL THEN v_scope.quantity
    ELSE LEAST(p_quantity, GREATEST(v_wish_quantity, v_scope.quantity))
  END;
  v_delta := COALESCE(v_quantity - v_scope.quantity, 0);

  UPDATE public.user_completed_wishs AS c
  SET quantity = CASE
        WHEN c.user_id = (SELECT auth.uid()) THEN COALESCE(v_quantity, c.quantity)
        ELSE GREATEST(1, LEAST(c.quantity + v_delta, GREATEST(v_wish_quantity, c.quantity)))
      END,
      completed_at = COALESCE(p_completed_at, c.completed_at)
  WHERE c.wish_id = p_wish_id
    AND c.user_id IN (
      SELECT public.completed_wish_targets(v_scope.wishlist_id, v_scope.all_members)
    );
END;
$$;
