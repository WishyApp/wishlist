-- Drop get_email_by_pseudo: it mapped a pseudo to its email for anon and
-- authenticated. Any signed-in user could list pseudos with search_users and
-- get the email of each one; with the public key alone (search_users is denied
-- to anon), anyone could get the email of any pseudo they guessed.
--
-- Pseudo sign-in now goes through the sign-in-with-pseudo Edge Function, which
-- resolves the email server-side with a service_role client and only returns
-- the session tokens. Nothing calls this function any more, so it is dropped
-- rather than revoked: no SECURITY DEFINER function returning emails is left.
--
-- App versions up to 1.1.2 call it to sign in with a pseudo (email sign-in
-- keeps working). Once on main, this migration reaches dev at once, and prod
-- with the next tag (cd.yml migrates before the builds are published) or the
-- next supabase-prod.yml run. So it is merged only after:
--   1. a release with the Edge Function is downloadable on both stores,
--   2. min_version is raised to that release on dev and prod
--      (docs/supabase-migrations.md, "Versions minimale et recommandée").
-- The block below enforces 2: on a project with users, it fails while
-- min_version is 1.1.2 or lower on a platform, which aborts the migration run.
-- 1.1.2 is the last release without the Edge Function: if another release
-- ships without it, raise the bound here. A fresh database (CI and local
-- replays: no user, versions at 0.0.0) is let through.

DO $$
DECLARE
  too_old text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM auth.users) THEN
    RETURN;
  END IF;
  SELECT string_agg(p.platform || ' ' || coalesce(v.min_version, 'missing'), ', ')
    INTO too_old
    FROM (VALUES ('ios'), ('android')) AS p(platform)
    LEFT JOIN public.app_versions v ON v.platform = p.platform
   WHERE v.min_version IS NULL
      OR string_to_array(v.min_version, '.')::int[] <= ARRAY[1, 1, 2];
  IF too_old IS NOT NULL THEN
    RAISE EXCEPTION 'get_email_by_pseudo is still used by the app versions allowed in (min_version: %)', too_old
      USING HINT = 'Raise min_version above 1.1.2 on both platforms once a release with the sign-in-with-pseudo Edge Function is downloadable, then run the migrations again.';
  END IF;
END $$;

DROP FUNCTION IF EXISTS public.get_email_by_pseudo(text);

-- Tests: supabase-tests/anon_privileges.sql.
--
-- SELECT to_regprocedure('public.get_email_by_pseudo(text)');
--   -> NULL
-- SELECT routine_name, grantee FROM information_schema.routine_privileges
--  WHERE routine_schema = 'public' AND grantee IN ('anon', 'PUBLIC');
--   -> get_app_version_policy / anon only
