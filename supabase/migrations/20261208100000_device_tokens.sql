-- FCM tokens of the devices, for push notifications.
--
-- One row per device token. A token belongs to one account at a time: when
-- another account signs in on the same phone, registering the token moves it
-- to that account, so the previous account stops receiving pushes there.
--
-- Access: RLS is on, there is no policy and no grant for the clients. They go
-- through register_device_token and unregister_device_token, which act on
-- auth.uid() only. The service role (send-push) reads and deletes rows
-- directly. Deleting an account deletes its tokens (ON DELETE CASCADE).

-- 1. Table
CREATE TABLE IF NOT EXISTS public.device_tokens (
  token text PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE CASCADE,
  platform text NOT NULL,
  locale text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'device_tokens_platform_check'
      AND conrelid = 'public.device_tokens'::regclass
  ) THEN
    ALTER TABLE public.device_tokens
      ADD CONSTRAINT device_tokens_platform_check CHECK (platform IN ('ios', 'android'));
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'device_tokens_locale_check'
      AND conrelid = 'public.device_tokens'::regclass
  ) THEN
    ALTER TABLE public.device_tokens
      ADD CONSTRAINT device_tokens_locale_check CHECK (locale IN ('fr', 'en', 'hy'));
  END IF;
  -- An FCM registration token is about 160 characters: 512 leaves room.
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'device_tokens_token_max_length'
      AND conrelid = 'public.device_tokens'::regclass
  ) THEN
    ALTER TABLE public.device_tokens
      ADD CONSTRAINT device_tokens_token_max_length CHECK (char_length(token) <= 512);
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'device_tokens_token_not_empty'
      AND conrelid = 'public.device_tokens'::regclass
  ) THEN
    ALTER TABLE public.device_tokens
      ADD CONSTRAINT device_tokens_token_not_empty CHECK (token <> '');
  END IF;
END $$;

-- Foreign key index: the cascade of an account deletion and the lookup of the
-- tokens of a recipient.
CREATE INDEX IF NOT EXISTS device_tokens_user_id_idx ON public.device_tokens (user_id);

ALTER TABLE public.device_tokens ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.device_tokens FROM PUBLIC, anon, authenticated;

-- 2. Functions
-- Registers p_token for the caller. A token already held by another account
-- (another sign-in on the same phone) passes to the caller.
CREATE OR REPLACE FUNCTION public.register_device_token(
  p_token text, p_platform text, p_locale text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'not_authenticated' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- The profile is created at the pseudo step, after sign-up: a call before it
  -- would fail on the foreign key with a message nobody can read. Named error
  -- instead of a silent no-op, so that the app does not believe it registered.
  IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = (SELECT auth.uid())) THEN
    RAISE EXCEPTION 'profile_required';
  END IF;

  INSERT INTO public.device_tokens (token, user_id, platform, locale)
  VALUES (p_token, (SELECT auth.uid()), p_platform, p_locale)
  ON CONFLICT (token) DO UPDATE
    SET user_id = EXCLUDED.user_id,
        platform = EXCLUDED.platform,
        locale = EXCLUDED.locale,
        updated_at = now();

  -- At most 10 devices per account (send-push makes one FCM call per token and
  -- notification): the oldest ones go, never the token just registered.
  DELETE FROM public.device_tokens d
  WHERE d.user_id = (SELECT auth.uid())
    AND d.token NOT IN (
      SELECT t.token
      FROM public.device_tokens t
      WHERE t.user_id = (SELECT auth.uid())
      ORDER BY (t.token = p_token) DESC, t.updated_at DESC, t.created_at DESC
      LIMIT 10
    );
END $$;

REVOKE ALL ON FUNCTION public.register_device_token(text, text, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.register_device_token(text, text, text) TO authenticated;

-- Deletes p_token when it belongs to the caller. Nothing happens otherwise.
CREATE OR REPLACE FUNCTION public.unregister_device_token(p_token text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'not_authenticated' USING ERRCODE = 'insufficient_privilege';
  END IF;

  DELETE FROM public.device_tokens
  WHERE token = p_token AND user_id = (SELECT auth.uid());
END $$;

REVOKE ALL ON FUNCTION public.unregister_device_token(text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.unregister_device_token(text) TO authenticated;
