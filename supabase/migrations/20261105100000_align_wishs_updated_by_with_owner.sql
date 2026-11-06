-- Align wishs.updated_by with the owner of the wish's wishlist.
--
-- The UPDATE policy of wishs requires auth.uid() = updated_by on the new row,
-- and only the wishlist owner may update a wish, so updated_by can only ever
-- be the owner. Some old rows still carry another id (accounts deleted since,
-- with no profile left): 51 of 268 wishes in prod on 2026-11-05. Until #344
-- the app sent that stale value back when changing a wish's image, and the
-- policy rejected the update ("Une erreur est survenue").
--
-- set_wishs_updated_at must not fire: wishs.updated_at is the wishlist's last
-- activity (see 20261031100000), and this backfill is not activity.
--
-- Idempotent: rows already aligned are not touched.

ALTER TABLE public.wishs
  DISABLE TRIGGER set_wishs_updated_at;

UPDATE public.wishs AS w
  SET updated_by = wl.id_owner
  FROM public.wishlists AS wl
  WHERE wl.id = w.wishlist_id
    AND w.updated_by IS DISTINCT FROM wl.id_owner;

ALTER TABLE public.wishs
  ENABLE TRIGGER set_wishs_updated_at;
