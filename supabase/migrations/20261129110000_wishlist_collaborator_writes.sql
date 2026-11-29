-- Collaborative wishlists, part 2: members write the wishlist and its wishes.
--
-- Follows 20261129100000_wishlist_collaborators, which lets accepted
-- collaborators read. "Member" below = the owner or an accepted collaborator
-- (is_wishlist_member). A pending invitee writes nothing.
--
-- 1. wishlists: a member updates the wishlist, but a collaborator only
--    changes name, color and icon_url (plus updated_at and updated_by, which
--    the app sends with every update). Every other column stays the owner's:
--    visibility and can_owner_see_taken_wish apply to all the members (a
--    collaborator turning the bookings on would spoil the surprise for the
--    others), id_owner, deleted_at, is_closed and end_date too, and "order" is
--    the owner's sort order of their own wishlists. A column added later is
--    the owner's unless it is added to the list in check_wishlist_update.
--    Creating and deleting a wishlist stay the owner's (policies unchanged,
--    delete_or_archive_wishlist checks id_owner).
--
-- 2. wishs: a member adds, updates and deletes the wishes. updated_by is the
--    current user, as before, so it may now be a collaborator (the comment of
--    20261105100000 saying it can only be the owner no longer holds).
--    A wish never enters or leaves a collaborative wishlist (a wishlist with
--    at least one row in wishlist_collaborators, pending or accepted): moving
--    it would hand a wish of the common list to one member's personal list,
--    or the other way round. Moves between wishlists that are not
--    collaborative are unchanged, so in practice only the owner moves wishes,
--    between their own lists.
--
-- Both rules of 1. and 2. are triggers that check the statements the app
-- sends directly (current_user = authenticated). A SECURITY DEFINER function
-- runs as its owner and checks its own rules (delete_or_archive_wishlist and
-- restore_completed_wish only act for the owner); the service role and
-- maintenance statements are not checked.
--
-- 3. Wish images: a member writes the images of the wishes of the wishlist,
--    whoever uploaded them, so that the owner can replace an image a
--    collaborator added. The image path stays "<uploader id>/<wish id>/<file>";
--    can_write_wish_image now also accepts a path whose second folder is the
--    id of a wish the current user is a member of, and its legacy branch
--    ("<wish id>/...") accepts a member instead of the owner only.

-- 1. wishlists

CREATE OR REPLACE FUNCTION public.check_wishlist_update()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF current_user <> 'authenticated' OR (SELECT auth.uid()) = OLD.id_owner THEN
    RETURN NEW;
  END IF;

  IF (to_jsonb(NEW) - 'name' - 'color' - 'icon_url' - 'updated_at' - 'updated_by')
     IS DISTINCT FROM (to_jsonb(OLD) - 'name' - 'color' - 'icon_url' - 'updated_at' - 'updated_by') THEN
    RAISE EXCEPTION 'Only the owner of a wishlist can change these settings'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS check_wishlist_update ON public.wishlists;
CREATE TRIGGER check_wishlist_update
  BEFORE UPDATE ON public.wishlists
  FOR EACH ROW
  EXECUTE FUNCTION public.check_wishlist_update();

REVOKE ALL ON FUNCTION public.check_wishlist_update() FROM PUBLIC, anon, authenticated;

-- id_owner = the current user, or an accepted collaborator. WITH CHECK keeps
-- the same test on the new row: the owner cannot hand the wishlist over, and
-- the trigger above refuses a collaborator changing id_owner.
DROP POLICY IF EXISTS "Users can update their own wishlists" ON public.wishlists;
DROP POLICY IF EXISTS "Members can update their wishlists" ON public.wishlists;
CREATE POLICY "Members can update their wishlists"
  ON public.wishlists
  FOR UPDATE
  TO authenticated
  USING (
    (SELECT auth.uid()) = id_owner
    OR public.collaborator_role_of(id) IS NOT NULL
  )
  WITH CHECK (
    (
      (SELECT auth.uid()) = id_owner
      OR public.collaborator_role_of(id) IS NOT NULL
    )
    AND (SELECT auth.uid()) = updated_by
  );


-- 2. wishs

-- The wishlist has collaborators, pending or accepted. SECURITY DEFINER: the
-- trigger below reads the rows whatever the caller may read.
CREATE OR REPLACE FUNCTION public.is_collaborative_wishlist(p_wishlist_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.wishlist_collaborators c
    WHERE c.wishlist_id = p_wishlist_id
  );
$$;

REVOKE ALL ON FUNCTION public.is_collaborative_wishlist(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_collaborative_wishlist(bigint) TO authenticated;

CREATE OR REPLACE FUNCTION public.check_wish_move()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF current_user = 'authenticated'
     AND NEW.wishlist_id IS DISTINCT FROM OLD.wishlist_id
     AND (
       public.is_collaborative_wishlist(OLD.wishlist_id)
       OR public.is_collaborative_wishlist(NEW.wishlist_id)
     ) THEN
    RAISE EXCEPTION 'A wish cannot be moved into or out of a collaborative wishlist'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS check_wish_move ON public.wishs;
CREATE TRIGGER check_wish_move
  BEFORE UPDATE OF wishlist_id ON public.wishs
  FOR EACH ROW
  EXECUTE FUNCTION public.check_wish_move();

REVOKE ALL ON FUNCTION public.check_wish_move() FROM PUBLIC, anon, authenticated;

DROP POLICY IF EXISTS "Users can add wishes to their own wishlists" ON public.wishs;
DROP POLICY IF EXISTS "Members can add wishes to their wishlists" ON public.wishs;
CREATE POLICY "Members can add wishes to their wishlists"
  ON public.wishs
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_wishlist_member(wishlist_id)
    AND (SELECT auth.uid()) = updated_by
  );

-- USING checks the wishlist the wish is in, WITH CHECK the wishlist it ends
-- up in: the current user must be a member of both.
DROP POLICY IF EXISTS "Users can update wishes of their own wishlists" ON public.wishs;
DROP POLICY IF EXISTS "Members can update the wishes of their wishlists" ON public.wishs;
CREATE POLICY "Members can update the wishes of their wishlists"
  ON public.wishs
  FOR UPDATE
  TO authenticated
  USING (public.is_wishlist_member(wishlist_id))
  WITH CHECK (
    public.is_wishlist_member(wishlist_id)
    AND (SELECT auth.uid()) = updated_by
  );

DROP POLICY IF EXISTS "Enable delete for users based on user_id" ON public.wishs;
DROP POLICY IF EXISTS "Members can delete the wishes of their wishlists" ON public.wishs;
CREATE POLICY "Members can delete the wishes of their wishlists"
  ON public.wishs
  FOR DELETE
  TO authenticated
  USING (public.is_wishlist_member(wishlist_id));


-- 3. Wish images. Same signature, attributes and grants as in
-- 20261012120000_restrict_wish_images_to_owner; the storage policies call it
-- and are unchanged.

CREATE OR REPLACE FUNCTION public.can_write_wish_image(p_name text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT
    -- New layout: "<user id>/..."
    (storage.foldername(p_name))[1] = (SELECT auth.uid())::text
    -- New layout, uploaded by another member: "<user id>/<wish id>/..." of a
    -- wish in a wishlist the user is a member of.
    OR EXISTS (
      SELECT 1
      FROM public.wishs w
      WHERE w.id = CASE
            WHEN (storage.foldername(p_name))[2] ~ '^[0-9]{1,18}$'
            THEN (storage.foldername(p_name))[2]::bigint
          END
        AND public.is_wishlist_member(w.wishlist_id)
    )
    -- Legacy layout: "<wish id>/..." of a wish in a wishlist the user is a
    -- member of. Primary-key lookup on wishs; the CASE keeps the bigint cast
    -- from running on a folder that is not a number.
    OR EXISTS (
      SELECT 1
      FROM public.wishs w
      WHERE w.id = CASE
            WHEN (storage.foldername(p_name))[1] ~ '^[0-9]{1,18}$'
            THEN (storage.foldername(p_name))[1]::bigint
          END
        AND public.is_wishlist_member(w.wishlist_id)
    );
$$;

REVOKE ALL ON FUNCTION public.can_write_wish_image(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_write_wish_image(text) TO authenticated;


-- 4. Permissive policies add up (OR): fail if any INSERT, UPDATE, DELETE or
-- ALL policy other than the expected ones remains on wishlists and wishs, for
-- instance one created by hand on a project.
DO $$
DECLARE
  extra text;
BEGIN
  SELECT string_agg(format('%s: "%s" (%s)', tablename, policyname, cmd), ', ')
  INTO extra
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename IN ('wishlists', 'wishs')
    AND permissive = 'PERMISSIVE'
    AND cmd IN ('INSERT', 'UPDATE', 'DELETE', 'ALL')
    AND policyname NOT IN (
      -- wishlists
      'Users can create their own wishlists',
      'Members can update their wishlists',
      'Enable delete for users based on user_id',
      -- wishs
      'Members can add wishes to their wishlists',
      'Members can update the wishes of their wishlists',
      'Members can delete the wishes of their wishlists'
    );

  IF extra IS NOT NULL THEN
    RAISE EXCEPTION 'Unexpected write policies left: %', extra;
  END IF;
END $$;


-- Tests: supabase-tests/wishlist_collaborator_writes.sql.
