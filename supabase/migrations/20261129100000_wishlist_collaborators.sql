-- Collaborative wishlists, part 1: members, invitations and read rules.
--
-- A collaborative wishlist is managed by several users who receive the gifts
-- together (a couple for a housewarming, parents for a birth). Every member is
-- a co-beneficiary: wherever the owner of a wishlist is kept away from the
-- bookings today, the members are too. Spec: "Wishy - Listes collaboratives".
--
-- The owner stays wishlists.id_owner and has no row in wishlist_collaborators.
-- A row is an invitation (status pending) or a member (status accepted).
-- Declining, cancelling, leaving and removing delete the row.
--
-- This migration only lets members READ: their wishlist (even private), its
-- wishes, the other members' profiles, and the bookings under the same rule as
-- the owner. Writing wishes as a member comes with the next migration. The app
-- does not invite anyone yet, so nothing changes for the published versions:
-- with no row in the table every rule below answers as before.
--
-- 1. Table. Primary key: a random uuid, not (wishlist_id, user_id), for the
--    reason given in 20261126100000_opaque_booking_primary_keys: Realtime sends
--    the primary key of a deleted row to every subscriber of the table without
--    checking RLS, and must not tell who left which wishlist. The replica
--    identity is FULL so that filtered channels (user_id=eq.X) still receive
--    the deletes. Known limit, the same as on wish_taken_by_user: Realtime
--    applies a channel's filter to the old row before cutting it down to the
--    key, so a user who opens two channels (wishlist_id=eq.L and
--    user_id=eq.U) and sees the same id on both learns that U left or was
--    removed from L, though not what L holds.
--    No client writes: everything goes through the functions of section 4,
--    SECURITY DEFINER. A trigger keeps the owner out of the table and caps a
--    wishlist at 10 members, owner included (pending invitations count).
--
-- 2. Membership rules. The status filter (accepted) is written in ONE place,
--    collaborator_role_of. The other helpers build on it:
--    - collaborator_role_of(wishlist): role of the current user as an accepted
--      collaborator, NULL otherwise. Reads wishlist_collaborators only.
--    - is_linked_to_wishlist(wishlist): the current user has a row, pending or
--      accepted. Reads wishlist_collaborators only, so the SELECT policy of
--      wishlists can call it (see the note on INSERT ... RETURNING in
--      20261012100000_restrict_private_wishlist_reads).
--    - wishlist_role_of(wishlist): 'owner', the collaborator role or NULL.
--    - is_wishlist_member(wishlist): owner or accepted collaborator.
--
-- 3. Existing rules, redefined with the same signatures and grants:
--    - is_own_or_public_wishlist: "own" now includes an accepted collaborator.
--      can_read_wishlist, can_read_wish, can_read_completed_wish and
--      can_read_profile (owners of readable wishlists) follow.
--    - SELECT policy of wishlists: + any linked user. A pending invitee reads
--      the wishlist row (name, color, owner) to answer the invitation, not its
--      wishes.
--    - can_read_wish_bookings: a linked user (pending or accepted) follows the
--      owner's rule, can_owner_see_taken_wish, whatever the visibility.
--    - can_book_wish: a linked user cannot book in the wishlist.
--    - can_read_profile: + the users linked to a wishlist the current user is
--      linked to (owner and collaborators, pending or accepted): two members
--      are not necessarily friends.
--
-- Known limit: a user who booked a wish of a wishlist and is then invited to
-- it keeps the booking. They read it (a booker always reads their own
-- bookings) but no longer read the others'.

-- 1. Types, table, indexes, privileges

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type
    WHERE typname = 'wishlist_role' AND typnamespace = 'public'::regnamespace
  ) THEN
    CREATE TYPE public.wishlist_role AS ENUM ('editor', 'admin');
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_type
    WHERE typname = 'wishlist_invitation_status' AND typnamespace = 'public'::regnamespace
  ) THEN
    CREATE TYPE public.wishlist_invitation_status AS ENUM ('pending', 'accepted');
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS public.wishlist_collaborators (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  wishlist_id bigint NOT NULL
    REFERENCES public.wishlists (id) ON UPDATE CASCADE ON DELETE CASCADE,
  user_id uuid NOT NULL
    REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE CASCADE,
  role public.wishlist_role NOT NULL DEFAULT 'editor',
  status public.wishlist_invitation_status NOT NULL DEFAULT 'pending',
  invited_by uuid
    REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  responded_at timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT wishlist_collaborators_wishlist_id_user_id_key UNIQUE (wishlist_id, user_id),
  CONSTRAINT wishlist_collaborators_responded_at_check
    CHECK ((status = 'accepted') = (responded_at IS NOT NULL))
);

-- The unique key serves the lookups by wishlist_id (leading column).
CREATE INDEX IF NOT EXISTS wishlist_collaborators_user_id_idx
  ON public.wishlist_collaborators (user_id);
CREATE INDEX IF NOT EXISTS wishlist_collaborators_invited_by_idx
  ON public.wishlist_collaborators (invited_by);

-- Reads only for authenticated, under the policy below. Explicit, so that it
-- does not depend on the default privileges.
REVOKE ALL ON public.wishlist_collaborators FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.wishlist_collaborators TO authenticated;

ALTER TABLE public.wishlist_collaborators ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wishlist_collaborators REPLICA IDENTITY FULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'wishlist_collaborators'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.wishlist_collaborators;
  END IF;
END $$;


-- 2. Membership rules. SECURITY DEFINER with a pinned search_path: they read
-- wishlists and wishlist_collaborators without going through their policies.
-- They only answer about the current user (auth.uid()).

CREATE OR REPLACE FUNCTION public.collaborator_role_of(p_wishlist_id bigint)
RETURNS public.wishlist_role
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT c.role
  FROM public.wishlist_collaborators c
  WHERE c.wishlist_id = p_wishlist_id
    AND c.user_id = (SELECT auth.uid())
    AND c.status = 'accepted';
$$;

CREATE OR REPLACE FUNCTION public.is_linked_to_wishlist(p_wishlist_id bigint)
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
      AND c.user_id = (SELECT auth.uid())
  );
$$;

CREATE OR REPLACE FUNCTION public.wishlist_role_of(p_wishlist_id bigint)
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT CASE
    WHEN EXISTS (
      SELECT 1
      FROM public.wishlists wl
      WHERE wl.id = p_wishlist_id
        AND wl.id_owner = (SELECT auth.uid())
    ) THEN 'owner'
    ELSE public.collaborator_role_of(p_wishlist_id)::text
  END;
$$;

CREATE OR REPLACE FUNCTION public.is_wishlist_member(p_wishlist_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT public.wishlist_role_of(p_wishlist_id) IS NOT NULL;
$$;

REVOKE ALL ON FUNCTION public.collaborator_role_of(bigint) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_linked_to_wishlist(bigint) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.wishlist_role_of(bigint) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_wishlist_member(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.collaborator_role_of(bigint) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_linked_to_wishlist(bigint) TO authenticated;
GRANT EXECUTE ON FUNCTION public.wishlist_role_of(bigint) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_wishlist_member(bigint) TO authenticated;

-- A member reads every row of the wishlist (pending invitations included, the
-- owner manages them); an invitee reads their own row.
DROP POLICY IF EXISTS "Members read the collaborators of their wishlists" ON public.wishlist_collaborators;
CREATE POLICY "Members read the collaborators of their wishlists"
  ON public.wishlist_collaborators
  FOR SELECT
  TO authenticated
  USING (
    user_id = (SELECT auth.uid())
    OR public.is_wishlist_member(wishlist_id)
  );


-- 3. Table invariants, whoever writes (the functions below, or the service
-- role by hand): the owner is never a collaborator, a wishlist has at most 10
-- members including its owner and pending invitations, and updated_at is set
-- by the server. The wishlist row is locked so that two concurrent
-- invitations cannot both pass the limit.

CREATE OR REPLACE FUNCTION public.check_wishlist_collaborator()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_owner uuid;
BEGIN
  SELECT wl.id_owner INTO v_owner
  FROM public.wishlists wl
  WHERE wl.id = NEW.wishlist_id
  -- NO KEY: enough to serialize the invitations, without blocking the
  -- foreign key checks of the wishes added to the list meanwhile
  FOR NO KEY UPDATE;

  IF NEW.user_id = v_owner THEN
    RAISE EXCEPTION 'The owner of a wishlist cannot be one of its collaborators';
  END IF;

  IF (
    SELECT count(*)
    FROM public.wishlist_collaborators c
    WHERE c.wishlist_id = NEW.wishlist_id
  ) >= 9 THEN
    RAISE EXCEPTION 'A wishlist has at most 10 members';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS check_wishlist_collaborator ON public.wishlist_collaborators;
CREATE TRIGGER check_wishlist_collaborator
  BEFORE INSERT ON public.wishlist_collaborators
  FOR EACH ROW
  EXECUTE FUNCTION public.check_wishlist_collaborator();

CREATE OR REPLACE FUNCTION public.set_wishlist_collaborators_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS set_wishlist_collaborators_updated_at ON public.wishlist_collaborators;
CREATE TRIGGER set_wishlist_collaborators_updated_at
  BEFORE UPDATE ON public.wishlist_collaborators
  FOR EACH ROW
  EXECUTE FUNCTION public.set_wishlist_collaborators_updated_at();

REVOKE ALL ON FUNCTION public.check_wishlist_collaborator(),
  public.set_wishlist_collaborators_updated_at()
  FROM PUBLIC, anon, authenticated;


-- 4. Invitations and membership. The only way to write the table.

-- The owner invites accepted friends to a wishlist that is not archived. A
-- user already invited or already a member is skipped.
CREATE OR REPLACE FUNCTION public.invite_collaborators(
  p_wishlist_id bigint,
  p_user_ids uuid[]
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_me uuid := (SELECT auth.uid());
  v_user_id uuid;
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM public.wishlists wl
    WHERE wl.id = p_wishlist_id
      AND wl.id_owner = v_me
      AND wl.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Wishlist not found or not owned by current user';
  END IF;

  FOREACH v_user_id IN ARRAY COALESCE(p_user_ids, '{}') LOOP
    -- No friendship gives NULL: coalesce keeps the test a plain boolean
    IF NOT COALESCE(public.friendship_status_between(v_me, v_user_id) = 'accepted', false) THEN
      RAISE EXCEPTION 'Only accepted friends can be invited to a wishlist';
    END IF;

    -- Skipped before the insert, not by ON CONFLICT: the trigger runs before
    -- the conflict is detected and would count a full wishlist.
    IF NOT EXISTS (
      SELECT 1
      FROM public.wishlist_collaborators c
      WHERE c.wishlist_id = p_wishlist_id
        AND c.user_id = v_user_id
    ) THEN
      -- ON CONFLICT: the same user invited twice at the same time
      INSERT INTO public.wishlist_collaborators (wishlist_id, user_id, invited_by)
      VALUES (p_wishlist_id, v_user_id, v_me)
      ON CONFLICT (wishlist_id, user_id) DO NOTHING;
    END IF;
  END LOOP;
END;
$$;

-- The invitee accepts (the wishlist must not be archived) or declines (the
-- row is deleted).
CREATE OR REPLACE FUNCTION public.respond_to_invitation(
  p_wishlist_id bigint,
  p_accept boolean
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- A malformed call must not decline the invitation
  IF p_accept IS NULL THEN
    RAISE EXCEPTION 'p_accept must be true or false';
  END IF;

  IF p_accept THEN
    UPDATE public.wishlist_collaborators AS c
    SET status = 'accepted',
        responded_at = now()
    FROM public.wishlists AS wl
    WHERE c.wishlist_id = p_wishlist_id
      AND c.user_id = (SELECT auth.uid())
      AND c.status = 'pending'
      AND wl.id = c.wishlist_id
      AND wl.deleted_at IS NULL;
  ELSE
    DELETE FROM public.wishlist_collaborators AS c
    WHERE c.wishlist_id = p_wishlist_id
      AND c.user_id = (SELECT auth.uid())
      AND c.status = 'pending';
  END IF;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation not found';
  END IF;
END;
$$;

-- The owner cancels an invitation or removes a member.
CREATE OR REPLACE FUNCTION public.remove_collaborator(
  p_wishlist_id bigint,
  p_user_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  DELETE FROM public.wishlist_collaborators AS c
  USING public.wishlists AS wl
  WHERE c.wishlist_id = p_wishlist_id
    AND c.user_id = p_user_id
    AND wl.id = c.wishlist_id
    AND wl.id_owner = (SELECT auth.uid());

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Collaborator not found or wishlist not owned by current user';
  END IF;
END;
$$;

-- A member leaves the wishlist. An invitee declines with respond_to_invitation.
CREATE OR REPLACE FUNCTION public.leave_wishlist(p_wishlist_id bigint)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  DELETE FROM public.wishlist_collaborators AS c
  WHERE c.wishlist_id = p_wishlist_id
    AND c.user_id = (SELECT auth.uid())
    AND c.status = 'accepted';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Not a collaborator of this wishlist';
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.invite_collaborators(bigint, uuid[]) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.respond_to_invitation(bigint, boolean) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.remove_collaborator(bigint, uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.leave_wishlist(bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.invite_collaborators(bigint, uuid[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.respond_to_invitation(bigint, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.remove_collaborator(bigint, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.leave_wishlist(bigint) TO authenticated;


-- 4b. An invitation goes with the friendship it was sent in: when the owner
-- and the invitee are no longer friends (the friendship is deleted, rejected
-- or blocked), their pending invitations are cancelled. A member stays: they
-- leave the wishlist themselves, or the owner removes them.

CREATE OR REPLACE FUNCTION public.cancel_invitations_of_ended_friendship()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.status = 'accepted' THEN
    RETURN NULL;
  END IF;

  DELETE FROM public.wishlist_collaborators AS c
  USING public.wishlists AS wl
  WHERE wl.id = c.wishlist_id
    AND c.status = 'pending'
    AND (
      (wl.id_owner = OLD.requester_id AND c.user_id = OLD.receiver_id)
      OR (wl.id_owner = OLD.receiver_id AND c.user_id = OLD.requester_id)
    );
  RETURN NULL;
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_invitations_of_ended_friendship()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS cancel_invitations_of_ended_friendship ON public.friendships;
CREATE TRIGGER cancel_invitations_of_ended_friendship
  AFTER DELETE OR UPDATE OF status ON public.friendships
  FOR EACH ROW
  EXECUTE FUNCTION public.cancel_invitations_of_ended_friendship();


-- 5. Existing read rules. Same signatures, attributes and grants as their
-- last definition (20261012100000, 20261011000000, 20261018100000,
-- 20261018130000, 20261023120000).

-- The wishlist is the current user's, one they are an accepted collaborator
-- of, or public.
CREATE OR REPLACE FUNCTION public.is_own_or_public_wishlist(p_wishlist_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.wishlists wl
    WHERE wl.id = p_wishlist_id
      AND (
        wl.id_owner = (SELECT auth.uid())
        OR wl.visibility = 'public'
      )
  )
  OR public.collaborator_role_of(p_wishlist_id) IS NOT NULL;
$$;

DROP POLICY IF EXISTS "Users can read their own and public wishlists" ON public.wishlists;
CREATE POLICY "Users can read their own and public wishlists"
  ON public.wishlists
  FOR SELECT
  TO authenticated
  USING (
    id_owner = (SELECT auth.uid())
    OR visibility = 'public'
    OR public.has_booked_wish_in(id)
    OR public.is_linked_to_wishlist(id)
  );

-- The current user reads the bookings of other users on the wish: the
-- wishlist is theirs or they are an accepted collaborator of it, and it
-- allows seeing the bookings; or it is public and they are not linked to it.
-- A pending invitee reads none: they are a co-beneficiary to be, but must not
-- see the bookings of a list they have not joined (and may decline).
CREATE OR REPLACE FUNCTION public.can_read_wish_bookings(p_wish_id bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.wishs w
    JOIN public.wishlists wl ON wl.id = w.wishlist_id
    WHERE w.id = p_wish_id
      AND CASE
        WHEN wl.id_owner = (SELECT auth.uid())
          OR public.collaborator_role_of(wl.id) IS NOT NULL
          THEN wl.can_owner_see_taken_wish
        WHEN public.is_linked_to_wishlist(wl.id) THEN false
        ELSE wl.visibility = 'public'
      END
  );
$$;

-- Neither the owner nor a user linked to the wishlist books its wishes.
CREATE OR REPLACE FUNCTION public.can_book_wish(p_wish_id bigint, p_quantity bigint)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.wishs w
    JOIN public.wishlists wl ON wl.id = w.wishlist_id
    WHERE w.id = p_wish_id
      AND wl.id_owner <> (SELECT auth.uid())
      AND NOT public.is_linked_to_wishlist(wl.id)
      AND wl.visibility = 'public'
      AND NOT wl.is_closed
      AND wl.deleted_at IS NULL
      AND p_quantity BETWEEN 1 AND w.quantity
  );
$$;

-- As in 20261023120000, plus the users linked to a wishlist the current user
-- is linked to: as an invitee, its owner; as an accepted collaborator, the
-- owner and the other collaborators; as the owner, the collaborators.
CREATE OR REPLACE FUNCTION public.can_read_profile(p_profile_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    p_profile_id = (SELECT auth.uid())
    -- No friendship gives NULL: coalesce keeps the result a plain boolean
    OR COALESCE(public.friendship_status_between((SELECT auth.uid()), p_profile_id) IN ('pending', 'accepted'), false)
    OR EXISTS (
      SELECT 1
      FROM public.wishlists wl
      WHERE wl.id_owner = p_profile_id
        AND public.can_read_wishlist(wl.id)
    )
    OR EXISTS (
      SELECT 1
      FROM public.wish_taken_by_user t
      WHERE t.user_id = p_profile_id
        AND public.can_read_wish_bookings(t.wish_id)
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishlist_collaborators mine
      JOIN public.wishlists wl ON wl.id = mine.wishlist_id
      WHERE mine.user_id = (SELECT auth.uid())
        AND (
          -- An invitee reads the owner only, a member the other
          -- collaborators too (invitations included, as in the policy of
          -- wishlist_collaborators)
          wl.id_owner = p_profile_id
          OR (
            mine.status = 'accepted'
            AND EXISTS (
              SELECT 1
              FROM public.wishlist_collaborators other
              WHERE other.wishlist_id = mine.wishlist_id
                AND other.user_id = p_profile_id
            )
          )
        )
    )
    OR EXISTS (
      SELECT 1
      FROM public.wishlist_collaborators c
      JOIN public.wishlists wl ON wl.id = c.wishlist_id
      WHERE c.user_id = p_profile_id
        AND wl.id_owner = (SELECT auth.uid())
    );
$$;

REVOKE ALL ON FUNCTION public.is_own_or_public_wishlist(bigint) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.can_read_wish_bookings(bigint) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.can_book_wish(bigint, bigint) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.can_read_profile(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_own_or_public_wishlist(bigint) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_read_wish_bookings(bigint) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_book_wish(bigint, bigint) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_read_profile(uuid) TO authenticated;


-- Tests: supabase-tests/wishlist_collaborators.sql.
