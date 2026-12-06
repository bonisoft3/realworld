-- The owner's write over app_user, a public-read table whose row is its
-- reader's by its own id, which #Access cannot name as an owner column.
-- `article` and `comment` declare theirs (`anyone: "reader"`).
--
-- Idempotent via DROP POLICY IF EXISTS; initdb replays this on a fresh volume.

SET lock_timeout = '5s';
SET statement_timeout = '60s';

BEGIN;

DROP POLICY IF EXISTS app_user_app_user_update ON app_user;
CREATE POLICY app_user_app_user_update ON app_user FOR UPDATE TO app_user
  USING (id = auth_uid());
-- There is deliberately no INSERT and no DELETE arm on app_user: identities are
-- minted under the `service` role and never removed.

-- The column lever (ir test-handle-not-writable). An RLS policy gates which ROW
-- may be updated and never which COLUMNS, and 002_grants.sql emits a table-wide
-- GRANT UPDATE ON ALL TABLES TO app_user — so the policy above would happily let
-- `PATCH /crud/app_user?id=eq.<me> {"handle":"…"}` through on the reader's own
-- row. That is the case a row policy cannot cover, and Me.handle's "cannot
-- drift" justification rests on it: me.handle is a copy frozen at provisioning,
-- so one such PATCH would strand the person's own profile route. Narrowing, so
-- safe under decision 2's own rule; PostgREST answers 42501 on any other column.
REVOKE UPDATE ON app_user FROM app_user;
GRANT UPDATE (display_name, bio, image_url) ON app_user TO app_user;

COMMIT;
