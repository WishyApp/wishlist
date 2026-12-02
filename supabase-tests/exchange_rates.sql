-- Rules of exchange_rates and its daily job (20261129100001_exchange_rates,
-- 20261202100000_exchange_rates_service_role_grant).
--
-- Runs after all migrations, as postgres, in a transaction rolled back at the
-- end. Any unexpected result raises an error.

BEGIN;

-- Functions created by postgres have no EXECUTE for PUBLIC by default
-- (20261012110000_restrict_anon_privileges): the helpers below are called
-- after switching role. Rolled back with the rest.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

CREATE FUNCTION pg_temp.expect_denied(label text, statement text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE EXCEPTION 'FAIL %: allowed, expected a denial', label;
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'ok   % (denied)', label;
END $$;

CREATE FUNCTION pg_temp.expect_violation(label text, statement text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE statement;
  RAISE EXCEPTION 'FAIL %: allowed, expected a constraint violation', label;
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'ok   % (rejected)', label;
END $$;

CREATE FUNCTION pg_temp.expect_count(label text, query text, expected int)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  n int;
BEGIN
  EXECUTE query INTO n;
  IF n <> expected THEN
    RAISE EXCEPTION 'FAIL %: % row(s), expected %', label, n, expected;
  END IF;
  RAISE NOTICE 'ok   % (% row(s))', label, n;
END $$;

CREATE FUNCTION pg_temp.act_as(user_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', user_id::text, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
END $$;

CREATE FUNCTION pg_temp.act_as_anon()
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'anon', true);
  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
END $$;

CREATE FUNCTION pg_temp.act_as_service_role()
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'service_role', true);
END $$;

CREATE FUNCTION pg_temp.act_as_postgres()
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('role', 'postgres', true);
END $$;

INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-d000-00000000000a');
-- Sample currencies the migration does not seed
INSERT INTO public.exchange_rates (currency, rate) VALUES ('ZZA', 1.5);

-- authenticated reads, anon does not
SELECT pg_temp.act_as('00000000-0000-4000-d000-00000000000a');
SELECT pg_temp.expect_count('authenticated reads a rate',
  $$SELECT count(*) FROM public.exchange_rates WHERE currency = 'ZZA'$$, 1);

SELECT pg_temp.act_as_anon();
SELECT pg_temp.expect_denied('anon cannot read rates', $$SELECT * FROM public.exchange_rates$$);

-- authenticated cannot write
SELECT pg_temp.act_as('00000000-0000-4000-d000-00000000000a');
SELECT pg_temp.expect_denied('authenticated cannot insert',
  $$INSERT INTO public.exchange_rates (currency, rate) VALUES ('ZZB', 2)$$);
SELECT pg_temp.expect_denied('authenticated cannot update',
  $$UPDATE public.exchange_rates SET rate = 99 WHERE currency = 'ZZA'$$);
SELECT pg_temp.expect_denied('authenticated cannot delete',
  $$DELETE FROM public.exchange_rates WHERE currency = 'ZZA'$$);

-- The upsert the Edge Function runs (INSERT ... ON CONFLICT DO UPDATE) must
-- work as service_role. Guards against a later REVOKE: service_role also gets
-- ALL through the default privileges of the remote_schema migration.
SELECT pg_temp.act_as_service_role();
INSERT INTO public.exchange_rates (currency, rate) VALUES ('ZZA', 2.5), ('ZZD', 3)
  ON CONFLICT (currency) DO UPDATE SET rate = EXCLUDED.rate, updated_at = now();
SELECT pg_temp.expect_count('service_role upsert updates an existing rate',
  $$SELECT count(*) FROM public.exchange_rates WHERE currency = 'ZZA' AND rate = 2.5$$, 1);
SELECT pg_temp.expect_count('service_role upsert inserts a new rate',
  $$SELECT count(*) FROM public.exchange_rates WHERE currency = 'ZZD'$$, 1);

-- Column rules, as postgres
SELECT pg_temp.act_as_postgres();
SELECT pg_temp.expect_violation('currency must be three capital letters',
  $$INSERT INTO public.exchange_rates (currency, rate) VALUES ('eur', 1)$$);
SELECT pg_temp.expect_violation('rate must be positive',
  $$INSERT INTO public.exchange_rates (currency, rate) VALUES ('ZZC', 0)$$);

-- The daily job
SELECT pg_temp.expect_count('refresh job is scheduled at 05:07 UTC',
  $$SELECT count(*) FROM cron.job
    WHERE jobname = 'refresh-exchange-rates' AND schedule = '7 5 * * *'$$, 1);
SELECT pg_temp.expect_count('refresh job skips the call when a Vault secret is missing',
  $$SELECT count(*) FROM cron.job
    WHERE jobname = 'refresh-exchange-rates' AND command LIKE '%IS NOT NULL%'$$, 1);

ROLLBACK;
