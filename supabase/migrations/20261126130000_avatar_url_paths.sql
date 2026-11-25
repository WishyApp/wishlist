-- profiles.avatar_url holds a path of the avatars bucket, "<user id>/<file>".
--
-- Old versions of the app saved a full public URL instead,
-- "https://<project>.supabase.co/storage/v1/object/public/avatars/<path>".
-- The app still shows both (AvatarService.getAvatarUrl returns a URL as is and
-- builds one from a path), but everything that compares avatar_url with the
-- files of the bucket expects a path: the clean-up of orphan avatars would
-- take the current photo of such a profile for an orphan and delete it.
--
-- This migration turns these URLs into the path they point to, once. Only a
-- URL of the avatars bucket whose file exists in storage.objects is converted:
-- anything else (another host's image, a file already gone) is left as it is,
-- shown as before. The query string and fragment, if any, are dropped. The
-- path is not percent-decoded: the app writes plain names
-- (avatar_<timestamp>.webp), and the extracted part must match an object name
-- exactly, so an encoded name is simply left as a URL.
--
-- Idempotent: once converted, a value no longer starts with http and is not
-- touched again. Only UPDATE on public.profiles, no trigger of the repository
-- fires on avatar_url.

UPDATE public.profiles p
SET avatar_url = o.name
FROM storage.objects o
WHERE p.avatar_url ~ '^https?://'
  AND o.bucket_id = 'avatars'
  AND o.name = substring(
    p.avatar_url
    FROM '^https?://[^/]+/storage/v1/object/(?:public|sign|authenticated)/avatars/([^?#]+)'
  );

-- Tests: supabase-tests/avatar_url_paths.sql.
--
-- Verification (0 expected where every URL pointed to an existing file; the
-- rest is left as it was on purpose, to look at by hand):
--   SELECT count(*) FROM public.profiles WHERE avatar_url ~ '^https?://';
