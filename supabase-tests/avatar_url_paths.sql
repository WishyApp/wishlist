-- Conversion of full avatar URLs into bucket paths
-- (20261126130000_avatar_url_paths).
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error. The migration is replayed here
-- on fixtures: its UPDATE is copied below and must stay identical.

BEGIN;

CREATE FUNCTION pg_temp.expect_true(label text, condition boolean)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF condition IS NOT TRUE THEN
    RAISE EXCEPTION 'FAIL %', label;
  END IF;
  RAISE NOTICE 'ok   %', label;
END $$;

-- The avatars bucket is created by hand on the projects, not by a migration.
INSERT INTO storage.buckets (id, name) VALUES ('avatars', 'avatars')
ON CONFLICT (id) DO NOTHING;

INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-a7a7-000000000001'),
  ('00000000-0000-4000-a7a7-000000000002'),
  ('00000000-0000-4000-a7a7-000000000003'),
  ('00000000-0000-4000-a7a7-000000000004'),
  ('00000000-0000-4000-a7a7-000000000005'),
  ('00000000-0000-4000-a7a7-000000000006');

INSERT INTO storage.objects (bucket_id, name) VALUES
  ('avatars', '00000000-0000-4000-a7a7-000000000001/avatar_1.webp'),
  ('avatars', '00000000-0000-4000-a7a7-000000000002/avatar_2.webp'),
  ('avatars', '00000000-0000-4000-a7a7-000000000003/avatar_3.webp');

INSERT INTO public.profiles (id, pseudo, avatar_url) VALUES
  -- 1. Public URL of an existing file: converted.
  ('00000000-0000-4000-a7a7-000000000001', 'aup_1',
   'https://abc.supabase.co/storage/v1/object/public/avatars/00000000-0000-4000-a7a7-000000000001/avatar_1.webp'),
  -- 2. With a query string: converted, without it.
  ('00000000-0000-4000-a7a7-000000000002', 'aup_2',
   'https://abc.supabase.co/storage/v1/object/public/avatars/00000000-0000-4000-a7a7-000000000002/avatar_2.webp?t=1'),
  -- 3. Already a path: untouched.
  ('00000000-0000-4000-a7a7-000000000003', 'aup_3',
   '00000000-0000-4000-a7a7-000000000003/avatar_3.webp'),
  -- 4. URL of a file that no longer exists: left as it is.
  ('00000000-0000-4000-a7a7-000000000004', 'aup_4',
   'https://abc.supabase.co/storage/v1/object/public/avatars/00000000-0000-4000-a7a7-000000000004/gone.webp'),
  -- 5. Image of another site: left as it is.
  ('00000000-0000-4000-a7a7-000000000005', 'aup_5',
   'https://lh3.googleusercontent.com/a/photo.jpg'),
  -- 6. No avatar.
  ('00000000-0000-4000-a7a7-000000000006', 'aup_6', NULL);

-- Same statement as the migration, run twice: the second run changes nothing.
CREATE FUNCTION pg_temp.convert() RETURNS integer LANGUAGE plpgsql AS $$
DECLARE
  n integer;
BEGIN
  UPDATE public.profiles p
  SET avatar_url = o.name
  FROM storage.objects o
  WHERE p.avatar_url ~ '^https?://'
    AND o.bucket_id = 'avatars'
    AND o.name = substring(
      p.avatar_url
      FROM '^https?://[^/]+/storage/v1/object/(?:public|sign|authenticated)/avatars/([^?#]+)'
    );
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $$;

SELECT pg_temp.expect_true('two URLs converted', pg_temp.convert() = 2);
SELECT pg_temp.expect_true('a second run converts nothing', pg_temp.convert() = 0);

SELECT pg_temp.expect_true('every profile has the expected avatar_url',
  (SELECT array_agg(coalesce(avatar_url, '<null>') ORDER BY id) FROM public.profiles
   WHERE id::text LIKE '00000000-0000-4000-a7a7-%')
  = ARRAY[
    '00000000-0000-4000-a7a7-000000000001/avatar_1.webp',
    '00000000-0000-4000-a7a7-000000000002/avatar_2.webp',
    '00000000-0000-4000-a7a7-000000000003/avatar_3.webp',
    'https://abc.supabase.co/storage/v1/object/public/avatars/00000000-0000-4000-a7a7-000000000004/gone.webp',
    'https://lh3.googleusercontent.com/a/photo.jpg',
    '<null>'
  ]);

ROLLBACK;
