-- The refresh-exchange-rates Edge Function upserts into exchange_rates as
-- service_role. Bypassing RLS does not exempt a role from GRANTs: until now the
-- write worked only through the default privileges of postgres in public.
-- Make the grant explicit (idempotent). Tested in supabase-tests/exchange_rates.sql.
GRANT SELECT, INSERT, UPDATE ON TABLE public.exchange_rates TO service_role;
