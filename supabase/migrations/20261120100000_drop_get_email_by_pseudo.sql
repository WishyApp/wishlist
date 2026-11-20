-- Drop get_email_by_pseudo: it mapped any pseudo to its email for anon and
-- authenticated, and search_users lists pseudos, so every email could be
-- enumerated with the public key.
--
-- Pseudo sign-in now goes through the sign-in-with-pseudo Edge Function, which
-- resolves the email server-side with a service_role client and only returns
-- the session tokens. Nothing calls this function any more, so it is dropped
-- rather than revoked: no SECURITY DEFINER function returning emails is left.
--
-- App versions released before the Edge Function call it to sign in with a
-- pseudo (email sign-in keeps working). Nothing gates this migration: once on
-- main, the next tag or supabase-prod.yml run applies it to prod, before any
-- new build is published. So it is merged only after:
--   1. a release with the Edge Function is downloadable on both stores,
--   2. min_version is raised to that release on prod (docs/supabase-migrations.md,
--      "Versions minimale et recommandée").
-- Then supabase-prod.yml can apply it: the versions still in use support it.

DROP FUNCTION IF EXISTS public.get_email_by_pseudo(text);

-- Tests: supabase-tests/anon_privileges.sql.
--
-- SELECT to_regprocedure('public.get_email_by_pseudo(text)');
--   -> NULL
-- SELECT routine_name, grantee FROM information_schema.routine_privileges
--  WHERE routine_schema = 'public' AND grantee IN ('anon', 'PUBLIC');
--   -> get_app_version_policy / anon only
