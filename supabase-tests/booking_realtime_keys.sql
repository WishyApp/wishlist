-- Realtime keys of wish_taken_by_user and user_completed_wishs
-- (20261126100000_opaque_booking_primary_keys).
--
-- Realtime sends the primary key of a deleted row to every subscriber of the
-- table: it must be the opaque id, not (user_id, wish_id). (user_id, wish_id)
-- stays unique, and the replica identity stays FULL so that the app's
-- filters on user_id / wish_id keep applying to DELETE events.
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

DO $$
DECLARE
  t text;
  cols text[];
  uid uuid := '00000000-0000-4000-e000-0000000000a1';
  v_wishlist_id bigint;
  v_wish_id bigint;
  first_id uuid;
BEGIN
  FOREACH t IN ARRAY ARRAY['wish_taken_by_user', 'user_completed_wishs'] LOOP
    SELECT array_agg(a.attname::text ORDER BY k.ord)
      INTO cols
      FROM pg_constraint c
      CROSS JOIN LATERAL unnest(c.conkey) WITH ORDINALITY AS k(attnum, ord)
      JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = k.attnum
     WHERE c.conrelid = format('public.%I', t)::regclass AND c.contype = 'p';
    IF cols IS DISTINCT FROM ARRAY['id'] THEN
      RAISE EXCEPTION 'FAIL % primary key is %, expected {id}', t, cols;
    END IF;
    RAISE NOTICE 'ok   % primary key is (id)', t;

    IF (SELECT format_type(atttypid, atttypmod) FROM pg_attribute
         WHERE attrelid = format('public.%I', t)::regclass
           AND attname = 'id') <> 'uuid' THEN
      RAISE EXCEPTION 'FAIL %.id must be a uuid (opaque, not a counter)', t;
    END IF;
    RAISE NOTICE 'ok   %.id is a uuid', t;

    IF NOT EXISTS (
      SELECT 1 FROM pg_constraint c
       WHERE c.conrelid = format('public.%I', t)::regclass
         AND c.contype = 'u'
         AND (SELECT array_agg(a.attname::text ORDER BY a.attname)
                FROM pg_attribute a
               WHERE a.attrelid = c.conrelid AND a.attnum = ANY (c.conkey))
             = ARRAY['user_id', 'wish_id']
    ) THEN
      RAISE EXCEPTION 'FAIL % has no UNIQUE (user_id, wish_id)', t;
    END IF;
    RAISE NOTICE 'ok   % keeps UNIQUE (user_id, wish_id)', t;

    IF (SELECT relreplident FROM pg_class
         WHERE oid = format('public.%I', t)::regclass) <> 'f' THEN
      RAISE EXCEPTION
        'FAIL % must be REPLICA IDENTITY FULL (Realtime filters on DELETE)', t;
    END IF;
    RAISE NOTICE 'ok   % is REPLICA IDENTITY FULL', t;

    IF NOT EXISTS (
      SELECT 1 FROM pg_publication_tables
       WHERE pubname = 'supabase_realtime'
         AND schemaname = 'public'
         AND tablename = t
    ) THEN
      RAISE EXCEPTION 'FAIL % must be in the supabase_realtime publication', t;
    END IF;
    RAISE NOTICE 'ok   % is published to Realtime', t;
  END LOOP;

  -- Behaviour: an insert without id gets one, a second row for the same
  -- (user_id, wish_id) is refused.
  INSERT INTO auth.users (id) VALUES (uid);
  INSERT INTO public.profiles (id, pseudo) VALUES (uid, 'realtime_keys');
  INSERT INTO public.wishlists (name, id_owner, color, updated_by)
    VALUES ('realtime keys', uid, '#FFFFFF', uid) RETURNING id INTO v_wishlist_id;
  INSERT INTO public.wishs (name, description, quantity, wishlist_id, updated_by)
    VALUES ('realtime keys', '', 1, v_wishlist_id, uid) RETURNING id INTO v_wish_id;

  INSERT INTO public.wish_taken_by_user (user_id, wish_id)
    VALUES (uid, v_wish_id) RETURNING id INTO first_id;
  IF first_id IS NULL THEN
    RAISE EXCEPTION 'FAIL wish_taken_by_user.id not filled by default';
  END IF;
  BEGIN
    INSERT INTO public.wish_taken_by_user (user_id, wish_id) VALUES (uid, v_wish_id);
    RAISE EXCEPTION 'FAIL wish_taken_by_user accepted a second booking of the same wish';
  EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'ok   wish_taken_by_user refuses a duplicate (user_id, wish_id)';
  END;

  INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id)
    VALUES (uid, v_wish_id, v_wishlist_id) RETURNING id INTO first_id;
  IF first_id IS NULL THEN
    RAISE EXCEPTION 'FAIL user_completed_wishs.id not filled by default';
  END IF;
  BEGIN
    INSERT INTO public.user_completed_wishs (user_id, wish_id, from_wishlist_id)
      VALUES (uid, v_wish_id, v_wishlist_id);
    RAISE EXCEPTION 'FAIL user_completed_wishs accepted a second row for the same wish';
  EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'ok   user_completed_wishs refuses a duplicate (user_id, wish_id)';
  END;
END $$;

ROLLBACK;
