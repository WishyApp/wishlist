-- set_user_metadata (20261124100000_user_metadata_on_pseudo_update): the
-- pseudo reaches auth.users metadata on insert and on update of the pseudo.
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

CREATE FUNCTION pg_temp.expect_eq(label text, actual text, expected text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF actual IS DISTINCT FROM expected THEN
    RAISE EXCEPTION 'FAIL %: got %, expected %', label, actual, expected;
  END IF;
  RAISE NOTICE 'ok   %', label;
END $$;

CREATE FUNCTION pg_temp.metadata(user_id uuid, key text)
RETURNS text LANGUAGE sql AS $$
  SELECT raw_user_meta_data ->> key FROM auth.users WHERE id = user_id
$$;

CREATE FUNCTION pg_temp.act_as(user_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', COALESCE(user_id::text, ''), true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
END $$;

INSERT INTO auth.users (id, raw_user_meta_data) VALUES
  ('00000000-0000-4000-a000-00000000000a', '{"provider_hint": "kept"}');

SELECT pg_temp.act_as('00000000-0000-4000-a000-00000000000a');

INSERT INTO public.profiles (id, pseudo)
  VALUES ('00000000-0000-4000-a000-00000000000a', 'old_pseudo');

RESET ROLE;
SELECT pg_temp.expect_eq('insert sets pseudo',
  pg_temp.metadata('00000000-0000-4000-a000-00000000000a', 'pseudo'), 'old_pseudo');
SELECT pg_temp.expect_eq('insert sets display_name',
  pg_temp.metadata('00000000-0000-4000-a000-00000000000a', 'display_name'), 'old_pseudo');

SELECT pg_temp.act_as('00000000-0000-4000-a000-00000000000a');
UPDATE public.profiles SET pseudo = 'new_pseudo'
  WHERE id = '00000000-0000-4000-a000-00000000000a';

RESET ROLE;
SELECT pg_temp.expect_eq('update of pseudo sets pseudo',
  pg_temp.metadata('00000000-0000-4000-a000-00000000000a', 'pseudo'), 'new_pseudo');
SELECT pg_temp.expect_eq('update of pseudo sets display_name',
  pg_temp.metadata('00000000-0000-4000-a000-00000000000a', 'display_name'), 'new_pseudo');
SELECT pg_temp.expect_eq('other metadata kept',
  pg_temp.metadata('00000000-0000-4000-a000-00000000000a', 'provider_hint'), 'kept');

-- Metadata without a pseudo (the pseudo step loops on it): updating the
-- pseudo to its current value writes it back.
UPDATE auth.users SET raw_user_meta_data = raw_user_meta_data - 'pseudo'
  WHERE id = '00000000-0000-4000-a000-00000000000a';
SELECT pg_temp.act_as('00000000-0000-4000-a000-00000000000a');
UPDATE public.profiles SET pseudo = 'new_pseudo'
  WHERE id = '00000000-0000-4000-a000-00000000000a';

RESET ROLE;
SELECT pg_temp.expect_eq('same pseudo restores missing metadata',
  pg_temp.metadata('00000000-0000-4000-a000-00000000000a', 'pseudo'), 'new_pseudo');

-- An update that leaves the pseudo out does not touch the metadata.
UPDATE auth.users SET raw_user_meta_data = raw_user_meta_data - 'pseudo'
  WHERE id = '00000000-0000-4000-a000-00000000000a';
SELECT pg_temp.act_as('00000000-0000-4000-a000-00000000000a');
UPDATE public.profiles SET avatar_url = 'x'
  WHERE id = '00000000-0000-4000-a000-00000000000a';

RESET ROLE;
SELECT pg_temp.expect_eq('update without pseudo leaves metadata',
  pg_temp.metadata('00000000-0000-4000-a000-00000000000a', 'pseudo'), NULL);

ROLLBACK;
