-- Give wish_taken_by_user and user_completed_wishs a technical primary key,
-- so that Realtime DELETE events no longer tell who booked or received what.
--
-- Both tables are in the supabase_realtime publication. Realtime does not
-- check RLS on DELETE events: with RLS on, it reduces the old record to the
-- primary key columns and sends it to every subscriber whose filter matches,
-- including the channels that subscribe to the table without a filter (the
-- wishlist screen on wish_taken_by_user, the booked tab on
-- user_completed_wishs). With the primary key (user_id, wish_id), every
-- connected user learnt that user X cancelled a booking of wish Y, or that a
-- received wish was taken back (known limit noted in
-- 20261018100000_restrict_booking_reads and
-- 20261018120000_restrict_completed_wish_reads).
--
-- The primary key becomes id (a random uuid, which says nothing about the
-- row nor about how many rows exist). (user_id, wish_id) stays unique: a user
-- books or receives a wish once, the app updates the quantity of the existing
-- row. The unique index also keeps serving the lookups by user_id (leading
-- column), as the primary key did.
--
-- The replica identity stays FULL, on purpose. Realtime evaluates the filter
-- of a DELETE (user_id=eq.X, wish_id=eq.Y in the app) on the old row that
-- Postgres logs: with REPLICA IDENTITY DEFAULT that row would only hold id,
-- the filtered channels would stop receiving cancellations and the lists
-- would no longer update. FULL does not widen the payload: with RLS on, the
-- old record sent is cut down to the primary key whatever the replica
-- identity (realtime.apply_rls), i.e. to id after this migration.
--
-- Installed apps keep working without an update:
-- - no ON CONFLICT / upsert targets these tables (the app inserts plain rows
--   and updates or deletes them by user_id and wish_id), and no foreign key
--   references them;
-- - the new id column is filled by its default and ignored by the JSON models;
-- - the booked tab reads oldRecord['wish_id'] on user_completed_wishs events
--   to skip the other wishes: on a DELETE it is now missing and the tab
--   reloads, which it already does on any change of wishs.
--
-- What is left: an unfiltered subscriber still learns that some row was
-- deleted and when, without knowing which one.
--
-- Idempotent: the column is added if missing and the primary key is swapped
-- only while it is not (id) alone.

ALTER TABLE public.wish_taken_by_user
  ADD COLUMN IF NOT EXISTS id uuid NOT NULL DEFAULT gen_random_uuid();

ALTER TABLE public.user_completed_wishs
  ADD COLUMN IF NOT EXISTS id uuid NOT NULL DEFAULT gen_random_uuid();

DO $$
DECLARE
  t text;
  pk_name text;
  pk_columns text[];
BEGIN
  FOREACH t IN ARRAY ARRAY['wish_taken_by_user', 'user_completed_wishs'] LOOP
    SELECT c.conname,
           array_agg(a.attname::text ORDER BY k.ord)
      INTO pk_name, pk_columns
      FROM pg_constraint c
      CROSS JOIN LATERAL unnest(c.conkey) WITH ORDINALITY AS k(attnum, ord)
      JOIN pg_attribute a
        ON a.attrelid = c.conrelid AND a.attnum = k.attnum
     WHERE c.conrelid = format('public.%I', t)::regclass
       AND c.contype = 'p'
     GROUP BY c.conname;

    -- Uniqueness of (user_id, wish_id) is added before the old primary key
    -- goes, so that it is enforced at every step.
    IF NOT EXISTS (
      SELECT 1 FROM pg_constraint
       WHERE conrelid = format('public.%I', t)::regclass
         AND conname = t || '_user_id_wish_id_key'
    ) THEN
      EXECUTE format(
        'ALTER TABLE public.%I ADD CONSTRAINT %I UNIQUE (user_id, wish_id)',
        t, t || '_user_id_wish_id_key'
      );
    END IF;

    IF pk_columns IS DISTINCT FROM ARRAY['id'] THEN
      IF pk_name IS NOT NULL THEN
        EXECUTE format('ALTER TABLE public.%I DROP CONSTRAINT %I', t, pk_name);
      END IF;
      EXECUTE format(
        'ALTER TABLE public.%I ADD CONSTRAINT %I PRIMARY KEY (id)',
        t, t || '_pkey'
      );
    END IF;
  END LOOP;
END $$;

-- Already the case (20251111150215_remote_schema, 20260516000000_capture_remote_drift),
-- restated because the filters of the app on DELETE depend on it (see above).
ALTER TABLE public.wish_taken_by_user REPLICA IDENTITY FULL;
ALTER TABLE public.user_completed_wishs REPLICA IDENTITY FULL;


-- Verification: tests in supabase-tests/booking_realtime_keys.sql.
--
-- SELECT conrelid::regclass, conname, contype, pg_get_constraintdef(oid)
--   FROM pg_constraint
--  WHERE conrelid IN ('public.wish_taken_by_user'::regclass,
--                     'public.user_completed_wishs'::regclass)
--    AND contype IN ('p', 'u');
--   -> <table>_pkey PRIMARY KEY (id), <table>_user_id_wish_id_key UNIQUE (user_id, wish_id)
--
-- SELECT relname, relreplident FROM pg_class
--  WHERE oid IN ('public.wish_taken_by_user'::regclass,
--                'public.user_completed_wishs'::regclass);
--   -> f, f
