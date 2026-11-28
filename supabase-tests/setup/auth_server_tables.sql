-- Tables of the auth schema created by the Supabase Auth server (GoTrue) on
-- the projects, not by the Postgres image: the empty database of
-- scripts/check_supabase_migrations.sh does not have them. Run as
-- supabase_admin before the migrations, so that the migrations and the tests
-- that use them find them.
--
-- Only the columns, keys and grants the repository relies on, copied from dev
-- (checked on 2026-11-25). IF NOT EXISTS: a future image that creates them
-- keeps its own.

SET ROLE supabase_auth_admin;

-- One row per signed-in device (20261126110000_purge_inactive_auth_sessions).
CREATE TABLE IF NOT EXISTS auth.sessions (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  created_at timestamptz,
  updated_at timestamptz,
  refreshed_at timestamp without time zone,
  user_agent text,
  ip inet
);

ALTER TABLE auth.refresh_tokens
  ADD COLUMN IF NOT EXISTS session_id uuid REFERENCES auth.sessions (id) ON DELETE CASCADE;

-- As on the projects, where postgres can delete sessions.
GRANT ALL ON auth.sessions TO postgres;

RESET ROLE;
