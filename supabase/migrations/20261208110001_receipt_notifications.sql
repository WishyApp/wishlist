-- Notifications of the receipt requests (receipt_requests), queued from the
-- table itself so that the RPCs and the owner ticking a wish by hand
-- (sync_receipt_requests_with_received) are covered by the same rules:
--   receipt_requested  the owner is told that a booker asks whether they got
--                      the gift. A new request, or a request asked again after
--                      "not yet" (the row is rewritten: requested_at moves and
--                      the answer is cleared). Asking again while waiting
--                      returns the row unchanged: nothing to notify.
--   receipt_confirmed  the booker is told that the owner answered "received".
--                      "Not yet" notifies nobody.
-- The owner is told even where bookings are hidden from them: the booker chose
-- to send the request (see 20261206173000_receipt_requests.sql), the
-- exception to the rule that a booking is never revealed.
--
-- dedupe_key = request id + the timestamp of the event, so each request and
-- each answer rings once and a retry rings again.
--
-- A request that is deleted (cancel_receipt_request, withdrawn when the list is
-- archived, wish deleted) takes its pending receipt_requested with it: skipped,
-- so the owner is not told about a request they cannot find. A notification
-- send-push has claimed is out of reach (send-push checks again when it claims,
-- see 20261208120000).
--
-- Contract with send-push, keys of notifications.data (ids are JSON values,
-- data ->> gives the plain text):
--   receipt_requested:  booker_pseudo, wish_id, wishlist_id, wish_name
--   receipt_confirmed:  owner_pseudo, wish_id, wishlist_id, wish_name
-- The pseudos come from the row: the owner may not read the booker's profile.
--
-- Tests: supabase-tests/notifications_receipts.sql.

CREATE OR REPLACE FUNCTION public.notify_receipt_request()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_wishlist_id bigint;
  v_wish_name text;
BEGIN
  IF NEW.answer IS NULL
     AND (TG_OP = 'INSERT' OR NEW.requested_at IS DISTINCT FROM OLD.requested_at) THEN
    SELECT w.wishlist_id, w.name INTO v_wishlist_id, v_wish_name
    FROM public.wishs w WHERE w.id = NEW.wish_id;

    PERFORM public.enqueue_notification(
      NEW.owner_id, 'receipt_requested',
      NEW.id::text || ':' || NEW.requested_at::text,
      jsonb_build_object(
        'booker_pseudo', COALESCE(NEW.booker_pseudo, ''),
        'wish_id', NEW.wish_id,
        'wishlist_id', v_wishlist_id,
        'wish_name', COALESCE(v_wish_name, '')
      )
    );

  ELSIF NEW.answer = 'received'
        AND (TG_OP = 'INSERT' OR OLD.answer IS DISTINCT FROM 'received') THEN
    SELECT w.wishlist_id, w.name INTO v_wishlist_id, v_wish_name
    FROM public.wishs w WHERE w.id = NEW.wish_id;

    PERFORM public.enqueue_notification(
      NEW.booker_id, 'receipt_confirmed',
      NEW.id::text || ':' || NEW.answered_at::text,
      jsonb_build_object(
        'owner_pseudo', COALESCE(NEW.owner_pseudo, ''),
        'wish_id', NEW.wish_id,
        'wishlist_id', v_wishlist_id,
        'wish_name', COALESCE(v_wish_name, '')
      )
    );
  END IF;

  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.notify_receipt_request() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS notify_receipt_request_insert ON public.receipt_requests;
CREATE TRIGGER notify_receipt_request_insert
  AFTER INSERT ON public.receipt_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_receipt_request();

DROP TRIGGER IF EXISTS notify_receipt_request_update ON public.receipt_requests;
CREATE TRIGGER notify_receipt_request_update
  AFTER UPDATE OF requested_at, answer ON public.receipt_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_receipt_request();

CREATE OR REPLACE FUNCTION public.skip_receipt_requested_on_delete()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- dedupe_key is '<request id>:<requested_at>'. Ids are uuids: no LIKE
  -- wildcard in them.
  UPDATE public.notifications n
  SET status = 'skipped'
  WHERE n.recipient_id = OLD.owner_id
    AND n.type = 'receipt_requested'
    AND n.status = 'pending'
    AND n.dedupe_key LIKE OLD.id::text || ':%';
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.skip_receipt_requested_on_delete() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS skip_receipt_requested_on_delete ON public.receipt_requests;
CREATE TRIGGER skip_receipt_requested_on_delete
  AFTER DELETE ON public.receipt_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.skip_receipt_requested_on_delete();
