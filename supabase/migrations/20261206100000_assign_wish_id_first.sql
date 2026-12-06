-- The id of a wish is assigned before any other check of the row.
--
-- Fixes 20261204110000_wishlist_collaborator_writes (section 3), already
-- applied on dev:
--
-- 1. Postgres fires the BEFORE triggers of a table in name order, so
--    check_wish_icon_url ("...ic...") ran before check_wish_id ("...id..."):
--    on an insert, icon_url was compared to the id sent by the app, which
--    check_wish_id replaced only afterwards. A member could insert a wish with
--    the id of another user's wish and icon_url under that id: the check
--    passed, the id changed, and the new wish pointed at the image of the
--    other wish (deleted with the owner's rights when the new wish or its
--    wishlist is deleted). The trigger is now assign_wish_id, which sorts
--    before every other BEFORE trigger of wishs (a test checks it).
--
-- 2. check_wish_id kept an id equal to currval of the identity, but currval
--    holds for the whole session, and PostgREST reuses its connections from
--    one user to the next: a user could get back the id of a wish deleted on
--    the same connection, with its leftover images. For a statement sent by
--    the app, the id is now always the next one of the identity (one identity
--    value is spent per insert, the default's). generated_wish_id is dropped.

-- The next id of the identity of wishs. SECURITY DEFINER: the app has no
-- privilege on the sequence (20261012110000). Granted to authenticated, which
-- the trigger below runs as; calling it directly only spends identity values.
CREATE OR REPLACE FUNCTION public.next_wish_id()
RETURNS bigint
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT nextval(pg_get_serial_sequence('public.wishs', 'id'));
$$;

REVOKE ALL ON FUNCTION public.next_wish_id() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.next_wish_id() TO authenticated;

-- SECURITY INVOKER: current_user tells a statement sent by the app. An update
-- never changes the id.
CREATE OR REPLACE FUNCTION public.assign_wish_id()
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

  NEW.id := public.next_wish_id();
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.assign_wish_id() FROM PUBLIC, anon, authenticated;

-- Named to run first: check_wish_icon_url compares icon_url to the id.
DROP TRIGGER IF EXISTS check_wish_id ON public.wishs;
DROP TRIGGER IF EXISTS assign_wish_id ON public.wishs;
CREATE TRIGGER assign_wish_id
  BEFORE INSERT OR UPDATE OF id ON public.wishs
  FOR EACH ROW
  EXECUTE FUNCTION public.assign_wish_id();

DROP FUNCTION IF EXISTS public.check_wish_id();
DROP FUNCTION IF EXISTS public.generated_wish_id(bigint);
