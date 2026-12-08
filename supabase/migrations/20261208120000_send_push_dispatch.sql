-- Dispatch of the push notifications: what send-push (Edge Function, service
-- role) calls to take the rows of notifications and report on them, and what
-- calls send-push.
--
-- Claim. claim_notifications takes a batch of claimable rows: pending and due
-- (send_after <= now()), failed with fewer than 3 attempts, or sending for more
-- than 5 minutes (a send-push run that died). It marks them sending with
-- claimed_at = now() in one statement, the rows locked with FOR UPDATE SKIP
-- LOCKED: the call of the insert trigger and the one of the cron, running at
-- the same time, never take the same row. FCM is called after the claim,
-- outside any transaction.
--
-- In the same statement, the claim marks skipped, and does not return:
--   * a row with no device left: no device_tokens row of the recipient whose
--     token is absent from delivered_tokens;
--   * a collab_wishes_added row whose recipient is no longer the owner or an
--     accepted member of the wishlist, or whose wishlist is archived or gone.
--     A member removed during the 10 minutes of grouping must not get the
--     names of the wishes of a list they no longer read.
--
-- Devices. tokens lists the devices of the recipient not in delivered_tokens.
-- finish_notification adds the tokens that got the push to delivered_tokens:
-- a retry only goes to the devices that did not get it.
--
-- Calls of send-push, through pg_net, with the URL and the secret read from
-- Vault (project_url, push_secret), as refresh-exchange-rates does. When one
-- is missing (CI, a fresh local database) nothing is called.
--   * the insert trigger, once per transaction that queues a due row (pg_net
--     sends after the commit: one call sees every row of the transaction).
--     The grouped collab_wishes_added rows are due later: the cron takes them;
--   * the cron, every minute, when a row is claimable (due later, retries,
--     a lost call).
--
-- Tests: supabase-tests/notifications_dispatch.sql.

CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;

-- 1. Claim. The claimable predicate is written twice, here and in
-- has_claimable_notifications below: keep them the same. (A shared SQL
-- function would not be inlined, because of SET search_path, and would cost
-- the index on (status, send_after).)
CREATE OR REPLACE FUNCTION public.claim_notifications(p_limit integer DEFAULT 100)
RETURNS TABLE (id uuid, type public.notification_type, data jsonb, tokens jsonb)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  RETURN QUERY
  WITH claimed AS (
    UPDATE public.notifications n
    SET status = CASE
          WHEN NOT EXISTS (
                 SELECT 1 FROM public.device_tokens d
                 WHERE d.user_id = n.recipient_id
                   AND d.token <> ALL (n.delivered_tokens)
               )
            OR (n.type = 'collab_wishes_added' AND NOT EXISTS (
                 SELECT 1 FROM public.wishlists wl
                 WHERE wl.id = (n.data ->> 'wishlist_id')::bigint
                   AND wl.deleted_at IS NULL
                   AND n.recipient_id IN (SELECT public.wishlist_member_ids(wl.id))
               ))
          THEN 'skipped'::public.notification_status
          ELSE 'sending'::public.notification_status
        END,
        claimed_at = now()
    WHERE n.id IN (
      SELECT c.id
      FROM public.notifications c
      WHERE (c.status = 'pending' AND c.send_after <= now())
         OR (c.status = 'failed' AND c.attempts < 3)
         OR (c.status = 'sending' AND c.claimed_at < now() - interval '5 minutes')
      ORDER BY c.send_after
      LIMIT p_limit
      FOR UPDATE SKIP LOCKED
    )
    RETURNING n.id, n.type, n.data, n.status, n.recipient_id, n.delivered_tokens
  )
  SELECT
    cl.id,
    cl.type,
    cl.data,
    (
      SELECT jsonb_agg(
               jsonb_build_object('token', d.token, 'platform', d.platform, 'locale', d.locale)
               ORDER BY d.token
             )
      FROM public.device_tokens d
      WHERE d.user_id = cl.recipient_id
        AND d.token <> ALL (cl.delivered_tokens)
    )
  FROM claimed cl
  WHERE cl.status = 'sending';
END $$;

-- 2. End of a send. p_delivered: the tokens that got the push this time.
-- No error: sent. An error: failed, retried by a later claim while attempts
-- stays under 3.
CREATE OR REPLACE FUNCTION public.finish_notification(p_id uuid, p_delivered text[], p_error text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.notifications n
  SET delivered_tokens = ARRAY(
        SELECT DISTINCT t
        FROM unnest(n.delivered_tokens || COALESCE(p_delivered, '{}')) AS t
        ORDER BY t
      ),
      status = CASE WHEN p_error IS NULL THEN 'sent' ELSE 'failed' END::public.notification_status,
      sent_at = CASE WHEN p_error IS NULL THEN now() ELSE n.sent_at END,
      attempts = n.attempts + CASE WHEN p_error IS NULL THEN 0 ELSE 1 END,
      last_error = COALESCE(p_error, n.last_error)
  WHERE n.id = p_id;
END $$;

-- Every device left refused the token (UNREGISTERED): nothing to retry.
CREATE OR REPLACE FUNCTION public.skip_notification(p_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.notifications n
  SET status = 'skipped'
  WHERE n.id = p_id;
END $$;

REVOKE ALL ON FUNCTION public.claim_notifications(integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.finish_notification(uuid, text[], text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.skip_notification(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_notifications(integer) TO service_role;
GRANT EXECUTE ON FUNCTION public.finish_notification(uuid, text[], text) TO service_role;
GRANT EXECUTE ON FUNCTION public.skip_notification(uuid) TO service_role;

-- send-push deletes the tokens FCM refuses. Bypassing RLS does not exempt a
-- role from GRANTs: make the rights it needs explicit rather than rely on the
-- default privileges (see 20261202100000_exchange_rates_service_role_grant).
GRANT SELECT, DELETE ON TABLE public.device_tokens TO service_role;

-- 3. Calls of send-push. Internal: run by the trigger below and by the cron,
-- as postgres.
CREATE OR REPLACE FUNCTION public.has_claimable_notifications()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path = ''
AS $$
  -- Same predicate as claim_notifications.
  SELECT EXISTS (
    SELECT 1
    FROM public.notifications c
    WHERE (c.status = 'pending' AND c.send_after <= now())
       OR (c.status = 'failed' AND c.attempts < 3)
       OR (c.status = 'sending' AND c.claimed_at < now() - interval '5 minutes')
  );
$$;

-- Returns the id of the pg_net request, NULL when a secret is missing.
CREATE OR REPLACE FUNCTION public.call_send_push()
RETURNS bigint
LANGUAGE sql
SET search_path = ''
AS $$
  SELECT net.http_post(
    url := s.project_url || '/functions/v1/send-push',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', s.push_secret
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 30000
  )
  FROM (
    SELECT
      (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'project_url') AS project_url,
      (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'push_secret') AS push_secret
  ) AS s
  WHERE s.project_url IS NOT NULL AND s.push_secret IS NOT NULL;
$$;

REVOKE ALL ON FUNCTION public.has_claimable_notifications() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.call_send_push() FROM PUBLIC, anon, authenticated, service_role;

-- SECURITY DEFINER: reads Vault whichever role inserted the rows. Once per
-- transaction: a job that queues row by row (a statement per recipient) would
-- otherwise call send-push as many times, and pg_net only sends after the
-- commit anyway. The flag is set only when a call was queued.
CREATE OR REPLACE FUNCTION public.notify_send_push()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF current_setting('wishy.send_push_called', true) IS DISTINCT FROM 'on'
     AND EXISTS (SELECT 1 FROM new_rows r WHERE r.send_after <= now()) THEN
    IF public.call_send_push() IS NOT NULL THEN
      PERFORM set_config('wishy.send_push_called', 'on', true);
    END IF;
  END IF;
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION public.notify_send_push() FROM PUBLIC, anon, authenticated, service_role;

DROP TRIGGER IF EXISTS notify_send_push ON public.notifications;
CREATE TRIGGER notify_send_push
  AFTER INSERT ON public.notifications
  REFERENCING NEW TABLE AS new_rows
  FOR EACH STATEMENT
  EXECUTE FUNCTION public.notify_send_push();

-- 4. Every minute. Scheduling by name replaces an existing job.
SELECT cron.schedule(
  'send-push',
  '* * * * *',
  $cron$SELECT public.call_send_push() WHERE public.has_claimable_notifications()$cron$
);

-- To set before the first run (by hand, never in git), on dev and prod:
--   * Edge Function secret PUSH_SECRET;
--   * Vault secret push_secret, same value:
--     SELECT vault.create_secret('<value>', 'push_secret');
--   (project_url is already in Vault, see 20261129100001_exchange_rates.)
--
-- Verification:
--   SELECT jobname, schedule FROM cron.job WHERE jobname = 'send-push';
--   -- one row, * * * * *
