-- Show the friend name (20261213100000_profile_friend_names) in the texts the
-- database builds, to the readers who may see it: push notifications and the
-- year recap. The app resolves the names it shows itself.

-- 1. The name a user sees for another one: the friend name of the profile
-- when the viewer may read it (themselves, or an accepted friend), its pseudo
-- otherwise. NULL for a profile that no longer exists.
--
-- Internal (no EXECUTE for clients): it tells the friend name for any viewer.
-- SECURITY INVOKER: its callers are SECURITY DEFINER functions owned by
-- postgres, which read profile_friend_names without its policies.
CREATE OR REPLACE FUNCTION public.name_seen_by(p_viewer uuid, p_profile_id uuid)
RETURNS text
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT COALESCE(
    (SELECT n.name
       FROM public.profile_friend_names n
      WHERE n.profile_id = p_profile_id
        AND public.can_user_read_friend_name(p_viewer, p_profile_id)),
    (SELECT p.pseudo FROM public.profiles p WHERE p.id = p_profile_id)
  );
$$;

REVOKE ALL ON FUNCTION public.name_seen_by(uuid, uuid) FROM PUBLIC, anon, authenticated;

-- 2. Push notifications. The data of a row carries the pseudos copied when it
-- was queued, each next to the id of its user: actor_pseudo and actor_id,
-- friend_pseudo and friend_id, owner_pseudo and owner_id, booker_pseudo and
-- booker_id (20261208100001 and the next ones). send-push builds the texts
-- from them.
--
-- The claim gives send-push each <x>_pseudo replaced by the name the
-- recipient sees for <x>_id at the time of the send, not of the queuing: a
-- friend request rings with the pseudo (pending), the acceptance with the
-- friend name, and a friendship removed in between gives the pseudo back.
-- The stored data is left as it is. A key without a valid id next to it, or
-- whose profile is gone, keeps its copied value.
--
-- Internal, like name_seen_by.
CREATE OR REPLACE FUNCTION public.notification_data_for(p_recipient uuid, p_data jsonb)
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT CASE
    WHEN jsonb_typeof(p_data) IS DISTINCT FROM 'object' THEN p_data
    ELSE p_data || COALESCE((
      SELECT jsonb_object_agg(r.key, r.name)
      FROM (
        SELECT k.key,
               public.name_seen_by(
                 p_recipient,
                 -- A CASE, whose order is guaranteed: a malformed id is NULL,
                 -- not a failed claim
                 CASE WHEN pg_input_is_valid(p_data ->> (left(k.key, -length('_pseudo')) || '_id'), 'uuid')
                      THEN (p_data ->> (left(k.key, -length('_pseudo')) || '_id'))::uuid
                 END
               ) AS name
        FROM jsonb_object_keys(p_data) AS k(key)
        WHERE k.key LIKE '%\_pseudo'
      ) r
      WHERE r.name IS NOT NULL
    ), '{}'::jsonb)
  END;
$$;

REVOKE ALL ON FUNCTION public.notification_data_for(uuid, jsonb) FROM PUBLIC, anon, authenticated;

-- Redefined as in 20261208120000_send_push_dispatch, but for the data it
-- returns (marked below). Same signature, attributes and grants: CREATE OR
-- REPLACE keeps the grants, written again below.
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
      -- The only change from 20261208120000: the names of the data, as the
      -- recipient sees them now.
      public.notification_data_for(n.recipient_id, n.data),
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

REVOKE ALL ON FUNCTION public.claim_notifications(integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_notifications(integer) TO service_role;

-- 3. Year recap. most_gifted_friend is a friend the user offered wishes to:
-- their friend name when they gave one and are still friends. Redefined as in
-- 20261101100000_year_recap_profiles but for that key (marked below). Same
-- signature, attributes and grants.
CREATE OR REPLACE FUNCTION public.get_my_year_recap(p_year integer DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_user uuid := (SELECT auth.uid());
  v_year integer := COALESCE(p_year, extract(year FROM public.paris_today())::integer);
  v_stats jsonb;
  v_profile jsonb;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'not_authenticated' USING ERRCODE = 'invalid_authorization_specification';
  END IF;
  v_stats := public.year_recap_stats(v_user, v_year);
  v_profile := public.year_recap_pick_profile(v_stats);
  RETURN jsonb_build_object(
    'year', v_year,
    'stats', v_stats - 'most_gifted_friend',
    -- The only change from 20261101100000: the friend as the user sees them.
    -- year_recap_stats gives the pseudo, unique (profiles_pseudo_key): it
    -- finds the profile back.
    'most_gifted_friend', COALESCE(
      (SELECT public.name_seen_by(v_user, p.id)
         FROM public.profiles p
        WHERE p.pseudo = v_stats ->> 'most_gifted_friend'),
      v_stats ->> 'most_gifted_friend'
    ),
    'profile', v_profile || jsonb_build_object(
      'illustration_path',
      (SELECT p.illustration_path FROM public.year_recap_profiles p WHERE p.key = v_profile ->> 'key')
    )
  );
END $$;

REVOKE ALL ON FUNCTION public.get_my_year_recap(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_year_recap(integer) TO authenticated;

-- Tests: supabase-tests/friend_name_server_texts.sql.
