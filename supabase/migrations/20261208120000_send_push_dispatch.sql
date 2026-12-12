-- Dispatch of the push notifications: what send-push (Edge Function, service
-- role) calls to take the rows of notifications and report on them, and what
-- calls send-push.
--
-- Claim. claim_notifications takes a batch of claimable rows:
--   * pending and due (send_after <= now());
--   * failed with fewer than 3 attempts, once its backoff is over: 5 ^ attempts
--     minutes after its last claim (5 minutes after the first failure, 25
--     after the second);
--   * sending for more than 5 minutes (a send-push run that died). Taking it
--     back counts as an attempt: a row that kills every run it is in is sent
--     at most 3 times (the claim from pending, then two takes back). The take
--     back that would be the 4th send, attempts + 1 reaching 3 with the row
--     still sending, makes it failed instead.
-- When a whole batch is marked skipped or failed there is nothing to return,
-- and a run that stopped there would leave a backlog of stale rows in front of
-- the live ones: the claim goes on, a batch after the other (at most 40 a call),
-- until it has rows to send or nothing left to mark.
--
-- It marks them sending with claimed_at = now() in one statement, the rows
-- locked with FOR UPDATE SKIP LOCKED: the call of the insert trigger and the
-- one of the cron, running at the same time, never take the same row. FCM is
-- called after the claim, outside any transaction.
--
-- claimed_at is the ticket of the claim: finish_notification,
-- skip_notification and release_notifications only act on a row still
-- sending with the claimed_at send-push got. A run that lost its row (taken
-- back after 5 minutes by another run) can no longer change it.
--
-- In the same statement, the claim marks skipped, and does not return:
--   * a row more than 24 hours late (send_after): after an outage, a backlog
--     of stale pushes is worse than none;
--   * a friend_birthday row whose birthday (data.birthday) is already past;
--   * a row with no device left: no device_tokens row of the recipient whose
--     token is absent from delivered_tokens;
--   * a collab_wishes_added row whose recipient is no longer the owner or an
--     accepted member of the wishlist, or whose wishlist is archived or gone,
--     or whose wishlist_id is not a number. A member removed during the 10
--     minutes of grouping must not get the names of the wishes of a list they
--     no longer read;
--   * a receipt_requested row whose request is gone or answered: the request
--     of the notification (the id in front of the dedupe_key, '<request
--     id>:<requested_at>') is no longer a pending request of the recipient
--     (the booker cancelled, or the list was archived: the owner would find no
--     request). Not any request of the wish: it can have one per booker;
--   * a collab_invited row whose invitation is gone or answered: no pending
--     wishlist_collaborators row for data.wishlist_id and the recipient.
--   The triggers of 20261208110000 and 20261208110001 skip these rows as soon
--   as the request or the invitation goes; this is the same check for the rows
--   already claimed, or queued before the triggers.
--
-- Release. send-push stops after 30 seconds (no row started, no FCM call left
-- running past it): the rows it claimed and did not
-- process go back to pending with release_notifications, for the next run.
--
-- Devices. tokens lists the devices of the recipient not in delivered_tokens.
-- finish_notification adds the tokens that got the push to delivered_tokens,
-- as SHA-256 hashes (token_hash): a retry only goes to the devices that did not
-- get it, and the log never keeps a raw token for its 90 days.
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

-- Earlier signatures of this unmerged migration (the return types changed).
DROP FUNCTION IF EXISTS public.claim_notifications(integer);
DROP FUNCTION IF EXISTS public.finish_notification(uuid, text[], text);
DROP FUNCTION IF EXISTS public.skip_notification(uuid);

-- 1. Claim. The claimable predicate is written twice, here and in
-- has_claimable_notifications below: keep them the same. (A shared SQL
-- function would not be inlined, because of SET search_path, and would cost
-- the index on (status, send_after).) The rows to skip or fail are claimable
-- too: the claim is what marks them.
--
-- The casts of data are guarded (a CASE, whose order is guaranteed, unlike
-- the one of OR): a malformed value skips its row instead of failing the
-- whole claim.
CREATE OR REPLACE FUNCTION public.claim_notifications(p_limit integer DEFAULT 25)
RETURNS TABLE (
  id uuid,
  type public.notification_type,
  data jsonb,
  tokens jsonb,
  claimed_at timestamptz
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_marked integer;
  v_ids uuid[];
  v_batches integer := 0;
BEGIN
  LOOP
  v_batches := v_batches + 1;
  WITH claimed AS (
    UPDATE public.notifications n
    SET status = CASE
          WHEN n.status = 'sending' AND n.attempts >= 2
          THEN 'failed'::public.notification_status
          WHEN n.send_after < now() - interval '24 hours'
            -- A birthday that is past, missing or invalid (a row emptied by an
            -- unfriending is skipped at once, this is the belt and braces).
            OR (n.type = 'friend_birthday'
                AND COALESCE(CASE WHEN pg_input_is_valid(n.data ->> 'birthday', 'date')
                                  THEN (n.data ->> 'birthday')::date
                             END < public.paris_today(), true))
            OR NOT EXISTS (
                 SELECT 1 FROM public.device_tokens d
                 WHERE d.user_id = n.recipient_id
                   AND public.token_hash(d.token) <> ALL (n.delivered_tokens)
               )
            OR (n.type = 'collab_wishes_added' AND NOT EXISTS (
                 SELECT 1 FROM public.wishlists wl
                 WHERE wl.id = CASE WHEN (n.data ->> 'wishlist_id') ~ '^\d{1,18}$'
                                    THEN (n.data ->> 'wishlist_id')::bigint
                               END
                   AND wl.deleted_at IS NULL
                   AND n.recipient_id IN (SELECT public.wishlist_member_ids(wl.id))
               ))
            OR (n.type = 'receipt_requested' AND NOT EXISTS (
                 SELECT 1 FROM public.receipt_requests r
                 WHERE r.id::text = split_part(n.dedupe_key, ':', 1)
                   AND r.owner_id = n.recipient_id
                   AND r.answer IS NULL
               ))
            OR (n.type = 'collab_invited' AND NOT EXISTS (
                 SELECT 1 FROM public.wishlist_collaborators c
                 WHERE c.wishlist_id = CASE WHEN (n.data ->> 'wishlist_id') ~ '^\d{1,18}$'
                                            THEN (n.data ->> 'wishlist_id')::bigint
                                       END
                   AND c.user_id = n.recipient_id
                   AND c.status = 'pending'
               ))
            -- A request cancelled or answered while its row was being sent, then
            -- released: still skipped. The requester is the first part of the key.
            OR (n.type = 'friend_request' AND NOT EXISTS (
                 SELECT 1 FROM public.friendships f
                 WHERE f.requester_id = CASE WHEN pg_input_is_valid(split_part(n.dedupe_key, ':', 1), 'uuid')
                                             THEN split_part(n.dedupe_key, ':', 1)::uuid
                                        END
                   AND f.receiver_id = n.recipient_id
                   AND f.status = 'pending'
               ))
            -- The key is the friendship id: it must still exist, accepted.
            OR (n.type = 'friend_accepted' AND NOT EXISTS (
                 SELECT 1 FROM public.friendships f
                 WHERE f.id = CASE WHEN n.dedupe_key ~ '^\d{1,18}$' THEN n.dedupe_key::bigint END
                   AND f.requester_id = n.recipient_id
                   AND f.status = 'accepted'
               ))
          THEN 'skipped'::public.notification_status
          ELSE 'sending'::public.notification_status
        END,
        -- Taking back a lost run's row is an attempt, the one that makes the
        -- row failed included (attempts + 1 = 3).
        attempts = n.attempts + CASE WHEN n.status = 'sending' THEN 1 ELSE 0 END,
        last_error = CASE
          WHEN n.status = 'sending' AND n.attempts >= 2 THEN 'claim expired'
          ELSE n.last_error
        END,
        claimed_at = now()
    WHERE n.id IN (
      SELECT c.id
      FROM public.notifications c
      WHERE (c.status = 'pending' AND c.send_after <= now())
         OR (c.status = 'failed' AND c.attempts < 3
             AND c.claimed_at < now() - interval '1 minute' * power(5, c.attempts))
         OR (c.status = 'sending' AND c.claimed_at < now() - interval '5 minutes')
      ORDER BY c.send_after
      LIMIT p_limit
      FOR UPDATE SKIP LOCKED
    )
    RETURNING n.id, n.type, n.data, n.status, n.recipient_id, n.delivered_tokens, n.claimed_at
  )
  SELECT count(*), array_agg(c.id) FILTER (WHERE c.status = 'sending')
  INTO v_marked, v_ids
  FROM claimed c;

  IF COALESCE(array_length(v_ids, 1), 0) > 0 OR v_marked = 0 OR v_batches >= 40 THEN
    RETURN QUERY
    SELECT
      n.id,
      n.type,
      n.data,
      (
        SELECT jsonb_agg(
                 jsonb_build_object('token', d.token, 'platform', d.platform, 'locale', d.locale)
                 ORDER BY d.token
               )
        FROM public.device_tokens d
        WHERE d.user_id = n.recipient_id
          AND public.token_hash(d.token) <> ALL (n.delivered_tokens)
      ),
      n.claimed_at
    FROM public.notifications n
    WHERE n.id = ANY (COALESCE(v_ids, '{}'))
    ORDER BY n.send_after;
    RETURN;
  END IF;
  END LOOP;
END $$;

-- 2. End of a send. p_delivered: the tokens that got the push this time.
-- No error: sent. An error: failed, retried by a later claim while attempts
-- stays under 3. Only for the claim p_claimed_at, if the row is still
-- sending: returns false when another run took the row back meanwhile.
CREATE OR REPLACE FUNCTION public.finish_notification(
  p_id uuid,
  p_claimed_at timestamptz,
  p_delivered text[],
  p_error text
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.notifications n
  SET delivered_tokens = ARRAY(
        SELECT DISTINCT t
        FROM unnest(
          n.delivered_tokens
          || ARRAY(SELECT public.token_hash(d) FROM unnest(COALESCE(p_delivered, '{}')) AS d)
        ) AS t
        ORDER BY t
      ),
      status = CASE WHEN p_error IS NULL THEN 'sent' ELSE 'failed' END::public.notification_status,
      sent_at = CASE WHEN p_error IS NULL THEN now() ELSE n.sent_at END,
      attempts = n.attempts + CASE WHEN p_error IS NULL THEN 0 ELSE 1 END,
      last_error = COALESCE(p_error, n.last_error)
  WHERE n.id = p_id
    AND n.status = 'sending'
    AND n.claimed_at = p_claimed_at;
  RETURN FOUND;
END $$;

-- Every device left refused the token (UNREGISTERED): nothing to retry. Same
-- condition on the claim as finish_notification.
CREATE OR REPLACE FUNCTION public.skip_notification(p_id uuid, p_claimed_at timestamptz)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.notifications n
  SET status = 'skipped'
  WHERE n.id = p_id
    AND n.status = 'sending'
    AND n.claimed_at = p_claimed_at;
  RETURN FOUND;
END $$;

-- Rows claimed by a run that ran out of time before sending them: given back
-- for the next run, without counting an attempt. A row that already has
-- attempts was claimed from failed (or taken back): it goes back to failed,
-- immediately claimable (claimed_at set back by its whole backoff), not
-- waiting again a backoff that the aborted claim had restarted; the others go
-- back to pending. Returns the number of rows released.
CREATE OR REPLACE FUNCTION public.release_notifications(p_ids uuid[], p_claimed_at timestamptz)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_released integer;
BEGIN
  UPDATE public.notifications n
  SET status = CASE WHEN n.attempts > 0 THEN 'failed' ELSE 'pending' END::public.notification_status,
      claimed_at = CASE WHEN n.attempts > 0
        THEN now() - interval '1 minute' * power(5, n.attempts) - interval '1 second'
      END
  WHERE n.id = ANY (p_ids)
    AND n.status = 'sending'
    AND n.claimed_at = p_claimed_at;
  GET DIAGNOSTICS v_released = ROW_COUNT;
  RETURN v_released;
END $$;

REVOKE ALL ON FUNCTION public.claim_notifications(integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.finish_notification(uuid, timestamptz, text[], text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.skip_notification(uuid, timestamptz) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.release_notifications(uuid[], timestamptz) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_notifications(integer) TO service_role;
GRANT EXECUTE ON FUNCTION public.finish_notification(uuid, timestamptz, text[], text) TO service_role;
GRANT EXECUTE ON FUNCTION public.skip_notification(uuid, timestamptz) TO service_role;
GRANT EXECUTE ON FUNCTION public.release_notifications(uuid[], timestamptz) TO service_role;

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
  -- Same predicate as claim_notifications: true also for the rows the claim
  -- would only skip or fail (more than 24 hours late, past birthday, stale
  -- sending at its 3rd attempt, request or invitation gone), so that a run marks them.
  SELECT EXISTS (
    SELECT 1
    FROM public.notifications c
    WHERE (c.status = 'pending' AND c.send_after <= now())
       OR (c.status = 'failed' AND c.attempts < 3
           AND c.claimed_at < now() - interval '1 minute' * power(5, c.attempts))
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
    -- The caller must outlive the run: when pg_net hangs up, the Edge runtime
    -- may stop the function, and the rows it holds stay sending for 5 minutes
    -- (each take back counts as an attempt). A run starts no row after 30 s
    -- (defaultMaxRunMillis of send-push); the 30 s left cover the row in
    -- progress (10 s per FCM call, a few devices) and the final reports.
    timeout_milliseconds := 60000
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
--
-- Never fails the insert: the row is in the outbox, the cron sends it within a
-- minute if this call could not be queued (a broken secret, pg_net down).
CREATE OR REPLACE FUNCTION public.notify_send_push()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF current_setting('wishy.send_push_called', true) IS DISTINCT FROM 'on'
     AND EXISTS (SELECT 1 FROM new_rows r WHERE r.send_after <= now()) THEN
    BEGIN
      IF public.call_send_push() IS NOT NULL THEN
        PERFORM set_config('wishy.send_push_called', 'on', true);
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE WARNING 'notify_send_push: send-push not called (%): the cron will', SQLSTATE;
    END;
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
