-- The refresh-exchange-rates Edge Function upserts into exchange_rates as
-- service_role. Bypassing RLS does not exempt a role from GRANTs: the write
-- worked only through default privileges (service_role gets ALL on public
-- tables, see 20251111150215_remote_schema). Make the rights the function
-- needs explicit (idempotent). supabase-tests/exchange_rates.sql checks that
-- the upsert works as service_role.
GRANT SELECT, INSERT, UPDATE ON TABLE public.exchange_rates TO service_role;
