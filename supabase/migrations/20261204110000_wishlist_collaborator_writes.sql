-- Collaborative wishlists, part 2: members write the wishlist and its wishes.
--
-- Follows 20261204100000_wishlist_collaborators, which lets accepted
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
--    collaborator added; a former member no longer does, even their own
--    uploads; uploads only go under the uploader's own folder; and
--    wishs.icon_url only points at an image of its own wish. Details in
--    section 3.
--
-- Deployment: restore_completed_wish still moves a received wish out of an
-- archived collaborative wishlist, or into one, until
-- 20261204130000_shared_completed_wishes refuses it. Both go to production
-- together (same release).
--
-- Known limit: the images a collaborator uploaded are left in storage when
-- the owner deletes the wishlist (the wishes are gone when the app cleans up,
-- and they are not under the owner's folder).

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
  )
  -- Only about a wishlist the caller can read: it says nothing of the others
  AND public.can_read_wishlist(p_wishlist_id);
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


-- 3. Wish images. Same signature and grants as in
-- 20261012120000_restrict_wish_images_to_owner, now SECURITY DEFINER: it must
-- find the wish a path names even when the caller can no longer read it (a
-- former member of a private list), to refuse them. It only answers about the
-- current user.
--
-- A path "<user id>/<wish id>/..." of an existing wish: a member of its
-- wishlist reads, replaces and deletes it, whoever uploaded it (the owner
-- replaces the image a collaborator added); nobody else, the uploader
-- included once they left the wishlist. A path of a wish that does not exist
-- (any more): only "<user id>" itself, as before. Legacy "<wish id>/...": a
-- member of the wish's wishlist. Uploading (INSERT) also requires the first
-- folder to be the current user's (can_upload_wish_image): nobody files
-- objects under another user's folder.

-- The wishlist of the wish whose id is the [index] folder of [p_name], if
-- it exists. The CASE keeps the bigint cast from running on a folder that is
-- not a number.
CREATE OR REPLACE FUNCTION public.wish_image_wishlist_id(p_name text, p_index int)
RETURNS bigint
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT w.wishlist_id
  FROM public.wishs w
  WHERE w.id = CASE
      WHEN (storage.foldername(p_name))[p_index] ~ '^[0-9]{1,18}$'
      THEN (storage.foldername(p_name))[p_index]::bigint
    END;
$$;

REVOKE ALL ON FUNCTION public.wish_image_wishlist_id(text, int) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.can_write_wish_image(p_name text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT CASE
    -- Legacy layout: "<wish id>/..."
    WHEN public.wish_image_wishlist_id(p_name, 1) IS NOT NULL
      THEN public.is_wishlist_member(public.wish_image_wishlist_id(p_name, 1))
    -- "<user id>/<wish id>/..." of an existing wish
    WHEN public.wish_image_wishlist_id(p_name, 2) IS NOT NULL
      THEN public.is_wishlist_member(public.wish_image_wishlist_id(p_name, 2))
    -- Anything else under the user's own folder
    ELSE COALESCE((storage.foldername(p_name))[1] = (SELECT auth.uid())::text, false)
  END;
$$;

-- Uploading: the rule above, under the user's own folder (or the legacy
-- layout, kept for app versions that still upload to "<wish id>/").
CREATE OR REPLACE FUNCTION public.can_upload_wish_image(p_name text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT public.can_write_wish_image(p_name)
    AND (
      (storage.foldername(p_name))[1] = (SELECT auth.uid())::text
      OR public.wish_image_wishlist_id(p_name, 1) IS NOT NULL
    );
$$;

REVOKE ALL ON FUNCTION public.can_write_wish_image(text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.can_upload_wish_image(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_write_wish_image(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_upload_wish_image(text) TO authenticated;

-- Same policy name and bucket as in 20261012120000, through the upload rule.
DROP POLICY IF EXISTS "Users can upload their own wish images" ON storage.objects;
CREATE POLICY "Users can upload their own wish images"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'wish-images'
    AND public.can_upload_wish_image(name)
  );

-- The id of a wish is the database's: the storage rules above give a member
-- of a wish's wishlist the images under that wish id, so a user who chose the
-- id of a deleted wish for a new one of their own would get its leftover
-- images. An id sent by the app (it never sends one) is replaced by the next
-- one of the identity, and an update never changes it.
-- The id the identity generates for a new wish: [p_id] when the default of
-- the identity just generated it in this session (currval), a new one
-- otherwise. SECURITY DEFINER: the app has no privilege on the sequence
-- (20261012110000). Granted to authenticated, which the trigger below runs as;
-- calling it directly only spends identity values.
CREATE OR REPLACE FUNCTION public.generated_wish_id(p_id bigint)
RETURNS bigint
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_sequence text := pg_get_serial_sequence('public.wishs', 'id');
  v_generated bigint;
BEGIN
  BEGIN
    v_generated := currval(v_sequence);
  EXCEPTION WHEN object_not_in_prerequisite_state THEN
    v_generated := NULL;
  END;
  IF v_generated IS DISTINCT FROM p_id THEN
    RETURN nextval(v_sequence);
  END IF;
  RETURN p_id;
END;
$$;

REVOKE ALL ON FUNCTION public.generated_wish_id(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.generated_wish_id(bigint) TO authenticated;

-- SECURITY INVOKER: current_user tells a statement sent by the app.
CREATE OR REPLACE FUNCTION public.check_wish_id()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF current_user <> 'authenticated' THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    IF NEW.id IS DISTINCT FROM OLD.id THEN
      RAISE EXCEPTION 'The id of a wish cannot change' USING ERRCODE = '42501';
    END IF;
    RETURN NEW;
  END IF;

  NEW.id := public.generated_wish_id(NEW.id);
  RETURN NEW;
END;
$$;

-- Named to run before check_wish_icon_url, which compares icon_url to the id
DROP TRIGGER IF EXISTS check_wish_id ON public.wishs;
CREATE TRIGGER check_wish_id
  BEFORE INSERT OR UPDATE OF id ON public.wishs
  FOR EACH ROW
  EXECUTE FUNCTION public.check_wish_id();

REVOKE ALL ON FUNCTION public.check_wish_id() FROM PUBLIC, anon, authenticated;

-- The image of a wish is one of its own: an app user sets wishs.icon_url
-- to a path under this wish's folder ("<user id>/<wish id>/..." or legacy
-- "<wish id>/..."), or clears it. Otherwise a member could point a wish at the
-- image of another wish, which the owner's app deletes with the owner's
-- rights when that wish or its wishlist is deleted.
CREATE OR REPLACE FUNCTION public.check_wish_icon_url()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF current_user = 'authenticated'
     AND COALESCE(NEW.icon_url, '') <> ''
     AND (TG_OP = 'INSERT' OR NEW.icon_url IS DISTINCT FROM OLD.icon_url)
     AND split_part(NEW.icon_url, '/', 2) <> NEW.id::text
     AND split_part(NEW.icon_url, '/', 1) <> NEW.id::text THEN
    RAISE EXCEPTION 'The image of a wish must be under its own folder'
      USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS check_wish_icon_url ON public.wishs;
CREATE TRIGGER check_wish_icon_url
  BEFORE INSERT OR UPDATE OF icon_url ON public.wishs
  FOR EACH ROW
  EXECUTE FUNCTION public.check_wish_icon_url();

REVOKE ALL ON FUNCTION public.check_wish_icon_url() FROM PUBLIC, anon, authenticated;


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
