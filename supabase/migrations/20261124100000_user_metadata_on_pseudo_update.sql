-- Keep the pseudo in the auth metadata when a profile's pseudo changes.
--
-- set_user_metadata only fired AFTER INSERT on profiles, so a pseudo changed
-- afterwards (settings screen, or the pseudo step finishing an existing
-- profile, #360) left the old pseudo, or none, in auth.users metadata. The
-- app router reads that metadata to leave the pseudo step.
--
-- UPDATE OF pseudo fires whenever pseudo is in the SET list, even with the
-- same value: a retry of the pseudo step still writes the metadata.
--
-- Idempotent: CREATE OR REPLACE TRIGGER.

CREATE OR REPLACE TRIGGER "set_user_metadata"
  AFTER INSERT OR UPDATE OF "pseudo" ON "public"."profiles"
  FOR EACH ROW EXECUTE FUNCTION "public"."update_user_metadata"();
