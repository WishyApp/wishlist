-- Daily exchange rates, used by the app to convert the wishes' prices into the
-- viewer's currency (multi-currency, see docs/superpowers/specs/2026-11-29-devises-design.md).
--
-- exchange_rates.rate is the number of units of the currency for 1 USD. The
-- table is filled by the refresh-exchange-rates Edge Function, called once a
-- day by pg_cron through pg_net. Clients can read it, nothing else.

-- The remote_schema migration (20251111150215) dropped pg_net: the daily job
-- needs it back.
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;

CREATE TABLE IF NOT EXISTS public.exchange_rates (
  currency text PRIMARY KEY CHECK (currency ~ '^[A-Z]{3}$'),
  rate numeric NOT NULL CHECK (rate > 0),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.exchange_rates IS
  'Units of each currency for 1 USD, refreshed daily by the refresh-exchange-rates Edge Function.';

ALTER TABLE public.exchange_rates ENABLE ROW LEVEL SECURITY;

-- The Edge Function writes with the service role, which bypasses RLS and keeps
-- its own grants. Clients only read.
REVOKE ALL ON TABLE public.exchange_rates FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.exchange_rates TO authenticated;

DROP POLICY IF EXISTS "Authenticated users read exchange rates" ON public.exchange_rates;
CREATE POLICY "Authenticated users read exchange rates"
  ON public.exchange_rates
  FOR SELECT
  TO authenticated
  USING (true);

-- Every day at 05:07 UTC. Scheduling by name replaces an existing job, so this
-- stays idempotent. The URL and the secret come from Vault: when one is
-- missing (CI, a fresh local database) the SELECT returns no row and the job
-- does nothing.
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;

SELECT cron.schedule(
  'refresh-exchange-rates',
  '7 5 * * *',
  $cron$
  SELECT net.http_post(
    url := s.project_url || '/functions/v1/refresh-exchange-rates',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', s.cron_secret
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 30000
  )
  FROM (
    SELECT
      (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'project_url') AS project_url,
      (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'exchange_rates_cron_secret') AS cron_secret
  ) AS s
  WHERE s.project_url IS NOT NULL AND s.cron_secret IS NOT NULL
  $cron$
);

-- Tests: supabase-tests/exchange_rates.sql.
--
-- To set before the first run (Task 3 of the plan, by hand, never in git):
--   * Edge Function secrets: EXCHANGE_RATE_API_KEY, CRON_SECRET
--   * Vault secrets (SQL editor): project_url (https://<ref>.supabase.co) and
--     exchange_rates_cron_secret (same value as CRON_SECRET), with
--     SELECT vault.create_secret('<value>', '<name>');
--
-- Verification:
--   SELECT jobname, schedule FROM cron.job WHERE jobname = 'refresh-exchange-rates';
--   -- one row, 7 5 * * *
