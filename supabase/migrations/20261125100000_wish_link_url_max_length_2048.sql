-- Wish links are limited to 2048 characters instead of 500, like the wish
-- form of the app (wishLinkMaxLength in wish_form_fields.dart).
--
-- Product links shared from Amazon (Android share extras, browser address
-- bar) carry tracking parameters and often exceed 500 characters: the insert
-- failed with a generic "input too long" error. The app now shortens those
-- links (cleanWishLink), and 2048 leaves room for the other long ones.

ALTER TABLE public.wishs DROP CONSTRAINT IF EXISTS wishs_link_url_max_length;
ALTER TABLE public.wishs
  ADD CONSTRAINT wishs_link_url_max_length
  CHECK ((link_url IS NULL) OR (char_length(link_url) <= 2048));


-- Verification:
-- SELECT pg_get_constraintdef(oid) FROM pg_constraint
--   WHERE conrelid = 'public.wishs'::regclass AND conname = 'wishs_link_url_max_length';
--   -> CHECK (((link_url IS NULL) OR (char_length(link_url) <= 2048)))
