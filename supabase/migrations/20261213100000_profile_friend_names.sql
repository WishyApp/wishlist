-- Store an optional "name for my friends" per user, shown instead of the
-- pseudo to the user and to their accepted friends only.
--
-- The pseudo stays the public identifier: unique, used to sign in and to be
-- found by search_users, and shown to everyone else. The friend name is free
-- text (not unique, "Marie Dupont"), and a user without one keeps showing
-- their pseudo.
--
-- It is a table of its own, not a column of profiles, for the same reason as
-- profile_birthdays (20261023120000): profiles is readable by users who share
-- a pending friendship with the owner, by readers of the owner's wishlists and
-- by people who book on them (can_read_profile). A friend name must not follow
-- those rules: a stranger who sent a friend request must not get it.
--
-- The app reads the rows of its friends and shows name ?? pseudo; texts built
-- by the database (push notifications, year recap) resolve it for their reader
-- (next migration).

-- 1. Rule. Same as the birthday's, written on its own so that the two can
-- change independently: the reader is the owner, or an accepted friend
-- (pending, rejected and blocked do not count, whichever side asked).
--
-- Internal (no EXECUTE for clients): it tells it for any pair of users.
-- can_read_friend_name calls it with auth.uid().
CREATE OR REPLACE FUNCTION public.can_user_read_friend_name(p_reader uuid, p_owner uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  -- No friendship, or a NULL reader (no JWT), gives NULL: coalesce keeps the
  -- result a plain boolean, so that a NOT around it never grants anything
  SELECT COALESCE(
    p_owner = p_reader
    OR public.friendship_status_between(p_reader, p_owner) = 'accepted',
    false
  );
$$;

REVOKE ALL ON FUNCTION public.can_user_read_friend_name(uuid, uuid) FROM PUBLIC, anon, authenticated;

-- SECURITY DEFINER: friendship_status_between reads friendships without its
-- policies, as can_read_birthday does.
CREATE OR REPLACE FUNCTION public.can_read_friend_name(p_profile_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT public.can_user_read_friend_name((SELECT auth.uid()), p_profile_id);
$$;

REVOKE ALL ON FUNCTION public.can_read_friend_name(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_friend_name(uuid) TO authenticated;

-- 2. Table. One row per user, deleted with the profile (account deletion).
-- No row means no friend name: the app removes the row rather than storing an
-- empty one. The name is trimmed by the app, 50 characters at most like the
-- pseudo (profiles_pseudo_max_length), and has:
-- - no space of any kind at either end (no-break and ideographic included);
-- - no control character, line or paragraph separator (they would break the
--   pills and the push texts);
-- - no bidi mark, embedding, override or isolate (they would mirror the texts
--   around it);
-- - no invisible character (zero width space and non-joiner, word joiner,
--   invisible operators, BOM, Hangul filler): a name made only of them would
--   show as an empty pill, and the push would not fall back to "someone".
-- The zero width joiner of emoji sequences (U+200D) stays allowed.
CREATE TABLE IF NOT EXISTS public.profile_friend_names (
  profile_id uuid PRIMARY KEY REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE CASCADE,
  name text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT profile_friend_names_valid_name CHECK (
    char_length(name) BETWEEN 1 AND 50
    AND name !~ '^[[:space:]\u00A0\u1680\u2000-\u200A\u202F\u205F\u3000]|[[:space:]\u00A0\u1680\u2000-\u200A\u202F\u205F\u3000]$'
    AND name !~ '[[:cntrl:]\u061C\u200B\u200C\u200E\u200F\u2028-\u202E\u2060-\u2064\u2066-\u2069\uFEFF\u3164]'
  )
);

-- Nothing for anon; authenticated reads and writes under the policies below.
-- Explicit, so that it does not depend on the default privileges.
REVOKE ALL ON public.profile_friend_names FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profile_friend_names TO authenticated;

-- 3. Row level security. Writes are limited to the own row, and the WITH CHECK
-- keeps an update from handing a row to someone else.
ALTER TABLE public.profile_friend_names ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can read their own and their friends names" ON public.profile_friend_names;
CREATE POLICY "Users can read their own and their friends names"
  ON public.profile_friend_names
  FOR SELECT
  TO authenticated
  USING (public.can_read_friend_name(profile_id));

DROP POLICY IF EXISTS "Users can insert their own friend name" ON public.profile_friend_names;
CREATE POLICY "Users can insert their own friend name"
  ON public.profile_friend_names
  FOR INSERT
  TO authenticated
  WITH CHECK (profile_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Users can update their own friend name" ON public.profile_friend_names;
CREATE POLICY "Users can update their own friend name"
  ON public.profile_friend_names
  FOR UPDATE
  TO authenticated
  USING (profile_id = (SELECT auth.uid()))
  WITH CHECK (profile_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Users can delete their own friend name" ON public.profile_friend_names;
CREATE POLICY "Users can delete their own friend name"
  ON public.profile_friend_names
  FOR DELETE
  TO authenticated
  USING (profile_id = (SELECT auth.uid()));

-- 4. Policies add up (OR): fail if a permissive policy other than the ones
-- above exists on the table, for instance one created by hand on a project
-- (CREATE TABLE IF NOT EXISTS keeps a table that already exists, with its
-- policies), and if anon or PUBLIC got a privilege on it.
DO $$
DECLARE
  extra text;
BEGIN
  SELECT string_agg(format('"%s" (%s)', policyname, cmd), ', ')
  INTO extra
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'profile_friend_names'
    AND permissive = 'PERMISSIVE'
    AND policyname NOT IN (
      'Users can read their own and their friends names',
      'Users can insert their own friend name',
      'Users can update their own friend name',
      'Users can delete their own friend name'
    );
  IF extra IS NOT NULL THEN
    RAISE EXCEPTION 'unexpected permissive policy on profile_friend_names: %', extra
      USING HINT = 'Drop it: permissive policies add up and would widen who can read or write friend names.';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_class c, aclexplode(c.relacl) a
    WHERE c.oid = 'public.profile_friend_names'::regclass
      AND a.grantee IN (0, 'anon'::regrole)
  ) OR EXISTS (
    SELECT 1
    FROM pg_attribute t, aclexplode(t.attacl) a
    WHERE t.attrelid = 'public.profile_friend_names'::regclass
      AND t.attnum > 0
      AND a.grantee IN (0, 'anon'::regrole)
  ) THEN
    RAISE EXCEPTION 'anon or PUBLIC still has a privilege on profile_friend_names';
  END IF;
END $$;

-- Tests: supabase-tests/friend_name_policies.sql.
