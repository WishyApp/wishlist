-- Currency of a wish price and preferred currency of a profile.
--
-- wishs.currency: ISO 4217 code of wishs.price. Existing wishes are in EUR
-- (the app only knew the euro until now, see the multi-currency design,
-- decision 2). The column default also covers the builds already in the
-- stores, which do not send a currency on insert.
--
-- profiles.currency: the currency the person wants to see totals in. NULL
-- means "not chosen": the app then falls back on the currency of the device
-- country, and on EUR when it is not one it offers.
--
-- Idempotent: ADD COLUMN IF NOT EXISTS, and each constraint is added only if
-- it does not exist yet. The CHECK is validated against existing rows, which
-- all hold 'EUR' (or NULL).

ALTER TABLE public.wishs
  ADD COLUMN IF NOT EXISTS currency text NOT NULL DEFAULT 'EUR';

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS currency text;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'wishs_currency_format'
      AND conrelid = 'public.wishs'::regclass
  ) THEN
    ALTER TABLE public.wishs
      ADD CONSTRAINT wishs_currency_format CHECK (currency ~ '^[A-Z]{3}$');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'profiles_currency_format'
      AND conrelid = 'public.profiles'::regclass
  ) THEN
    ALTER TABLE public.profiles
      ADD CONSTRAINT profiles_currency_format CHECK (currency ~ '^[A-Z]{3}$');
  END IF;
END $$;
