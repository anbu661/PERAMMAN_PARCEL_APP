-- 0003_prod_hardening.sql | PERAMMAN Parcel Service | applies on top of 0002_security_fixes.sql
-- Run as the database OWNER (not parcel_app). Take a backup first.
--   psql -d parcel_db -v ON_ERROR_STOP=1 -f migrations/0003_prod_hardening.sql
--
-- What it adds:
--   1. Re-dispatch support on dispatch_parcels (unloaded_at + unload_reason, partial unique index).
--   2. Mobile & auth safety: login lockout columns + helper functions, single active OTP per user,
--      device_id/platform on refresh_tokens, min_android_version/min_ios_version in system_settings.
--   3. Row-Level Security (RLS) on office-scoped operational tables so parcel_app reads are
--      strictly isolated by office (Admin sees all, unauthenticated sees 0 rows).
--   4. Unbounded tracking_id length (TEXT + format CHECK) so long prefixes/numbers never overflow.

BEGIN;

INSERT INTO schema_migrations(version) VALUES ('0003');   -- fails if 0003 already applied

-- =====================================================================
-- 1. Re-dispatch support (dispatch_parcels)
-- =====================================================================
ALTER TABLE dispatch_parcels DROP CONSTRAINT IF EXISTS dispatch_parcels_parcel_id_key;

ALTER TABLE dispatch_parcels
  ADD COLUMN unloaded_at   TIMESTAMPTZ,
  ADD COLUMN unload_reason VARCHAR(200),
  ADD CONSTRAINT dispatch_parcels_not_both_done
    CHECK (handed_over_at IS NULL OR unloaded_at IS NULL),
  ADD CONSTRAINT dispatch_parcels_unload_after_load
    CHECK (unloaded_at IS NULL OR unloaded_at >= loaded_at),
  ADD CONSTRAINT dispatch_parcels_unload_reason_req
    CHECK (unloaded_at IS NULL OR (unload_reason IS NOT NULL AND btrim(unload_reason) <> ''));

-- A parcel can only be on one non-unloaded trip at a time.
-- Once unloaded from a failed/reassigned trip, it may be loaded onto a new trip.
CREATE UNIQUE INDEX dispatch_parcels_one_active_per_parcel
  ON dispatch_parcels(parcel_id)
  WHERE unloaded_at IS NULL;

CREATE OR REPLACE FUNCTION dispatch_parcels_check() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE t dispatch_trips%rowtype; p parcels%rowtype;
BEGIN
  PERFORM require_user();
  IF tg_op = 'DELETE' THEN RAISE EXCEPTION 'Dispatch rows cannot be deleted'; END IF;
  IF tg_op = 'UPDATE' THEN
    IF new.trip_id <> old.trip_id OR new.parcel_id <> old.parcel_id OR new.loaded_at <> old.loaded_at THEN
      RAISE EXCEPTION 'Dispatch trip, parcel and loaded_at cannot be changed';
    END IF;
    IF old.handed_over_at IS NOT NULL OR old.unloaded_at IS NOT NULL THEN
      RAISE EXCEPTION 'A completed or unloaded dispatch row cannot be changed';
    END IF;
    IF new.handed_over_at IS NOT NULL AND new.unloaded_at IS NOT NULL THEN
      RAISE EXCEPTION 'A dispatch row cannot be both handed over and unloaded';
    END IF;
  ELSE
    new.loaded_at := now();
    new.handed_over_at := NULL;
    new.unloaded_at := NULL;
    new.unload_reason := NULL;
    SELECT * INTO t FROM dispatch_trips WHERE id = new.trip_id;
    SELECT * INTO p FROM parcels WHERE id = new.parcel_id;
    IF p.cancelled_at IS NOT NULL THEN RAISE EXCEPTION 'Parcel % is cancelled', p.tracking_id; END IF;
    IF p.office_id <> t.office_id THEN RAISE EXCEPTION 'Parcel % belongs to another office', p.tracking_id; END IF;
    IF p.destination_type <> 'HUB' OR p.hub_id <> t.hub_id THEN
      RAISE EXCEPTION 'Parcel % is not going to this trip''s hub', p.tracking_id;
    END IF;
  END IF;
  IF new.handed_over_at IS NOT NULL AND new.handed_over_at < new.loaded_at THEN
    RAISE EXCEPTION 'handed_over_at cannot be before loaded_at';
  END IF;
  IF new.unloaded_at IS NOT NULL AND new.unloaded_at < new.loaded_at THEN
    RAISE EXCEPTION 'unloaded_at cannot be before loaded_at';
  END IF;
  RETURN new;
END $$;

-- =====================================================================
-- 2. Mobile & auth safety
-- =====================================================================
ALTER TABLE users
  ADD COLUMN failed_login_attempts SMALLINT NOT NULL DEFAULT 0 CHECK (failed_login_attempts >= 0),
  ADD COLUMN locked_until          TIMESTAMPTZ;

-- Login lockout helpers: SECURITY DEFINER so the backend can record login failures/successes
-- before a user is authenticated, without relaxing users_before_write() protections.
CREATE FUNCTION record_login_failure(
  p_user_id      INTEGER,
  p_max_attempts SMALLINT DEFAULT 5,
  p_lock_minutes INTEGER  DEFAULT 15
) RETURNS TABLE (attempts SMALLINT, locked_until TIMESTAMPTZ)
LANGUAGE PLPGSQL SECURITY DEFINER AS $$
BEGIN
  IF p_max_attempts < 1 OR p_lock_minutes < 1 THEN
    RAISE EXCEPTION 'Invalid lockout parameters';
  END IF;
  RETURN QUERY
  UPDATE users u
     SET failed_login_attempts = u.failed_login_attempts + 1,
         locked_until = CASE
                          WHEN u.failed_login_attempts + 1 >= p_max_attempts
                          THEN now() + make_interval(mins => p_lock_minutes)
                          ELSE u.locked_until
                        END
   WHERE u.id = p_user_id AND u.is_active
  RETURNING u.failed_login_attempts, u.locked_until;
END $$;

CREATE FUNCTION record_login_success(p_user_id INTEGER) RETURNS void
LANGUAGE PLPGSQL SECURITY DEFINER AS $$
BEGIN
  UPDATE users
     SET failed_login_attempts = 0,
         locked_until = NULL
   WHERE id = p_user_id AND (failed_login_attempts <> 0 OR locked_until IS NOT NULL);
END $$;

-- Only one active (unused) password reset OTP per user at a time.
CREATE UNIQUE INDEX password_reset_otps_one_active_per_user
  ON password_reset_otps(user_id)
  WHERE used_at IS NULL;

-- Device/platform metadata on refresh tokens for per-device logout.
ALTER TABLE refresh_tokens
  ADD COLUMN device_id VARCHAR(128),
  ADD COLUMN platform  VARCHAR(7) CHECK (platform IS NULL OR platform IN ('ANDROID','IOS','WEB'));
CREATE INDEX ON refresh_tokens(user_id, device_id) WHERE revoked_at IS NULL;

-- Force-update version gates for mobile apps.
INSERT INTO system_settings(setting_key, setting_value)
VALUES ('min_android_version', '1.0.0'),
       ('min_ios_version',     '1.0.0')
ON CONFLICT (setting_key) DO NOTHING;

-- =====================================================================
-- 3. Unbounded tracking_id length (with format CHECK)
-- =====================================================================
DROP VIEW v_parcel_charges;

ALTER TABLE parcels
  ALTER COLUMN tracking_id TYPE TEXT,
  ADD CONSTRAINT parcels_tracking_id_format
    CHECK (tracking_id ~ '^[A-Z]{2,6}_[A-Z]{3}_[0-9]{6,}$');

CREATE VIEW v_parcel_charges AS
SELECT p.id AS parcel_id, p.tracking_id, p.booked_charge,
       COALESCE((SELECT c.new_charge FROM parcel_charge_corrections c WHERE c.parcel_id = p.id ORDER BY c.id DESC LIMIT 1),
                p.booked_charge) AS current_charge
  FROM parcels p;

-- =====================================================================
-- 4. Row-Level Security (RLS) for office-level read isolation
--    Owner (migrations/tests) bypasses RLS; parcel_app is strictly scoped.
-- =====================================================================
CREATE FUNCTION app_office_id() RETURNS INTEGER LANGUAGE sql STABLE AS
$$ SELECT office_id FROM users WHERE id = app_user_id() AND is_active $$;

-- parcels
ALTER TABLE parcels ENABLE ROW LEVEL SECURITY;
CREATE POLICY parcels_office_select ON parcels FOR SELECT USING (
  app_role() = 'ADMIN'
  OR (app_role() IN ('MANAGER','COLLECTOR') AND office_id = app_office_id())
);
CREATE POLICY parcels_office_insert ON parcels FOR INSERT WITH CHECK (
  app_role() = 'MANAGER' AND office_id = app_office_id()
);
CREATE POLICY parcels_office_update ON parcels FOR UPDATE
  USING (app_role() = 'ADMIN' OR (app_role() IN ('MANAGER','COLLECTOR') AND office_id = app_office_id()))
  WITH CHECK (app_role() = 'ADMIN' OR (app_role() IN ('MANAGER','COLLECTOR') AND office_id = app_office_id()));

-- crackers_shops
ALTER TABLE crackers_shops ENABLE ROW LEVEL SECURITY;
CREATE POLICY shops_office_select ON crackers_shops FOR SELECT USING (
  app_role() = 'ADMIN'
  OR (app_role() IN ('MANAGER','COLLECTOR') AND office_id = app_office_id())
);
CREATE POLICY shops_admin_write ON crackers_shops FOR ALL
  USING (app_role() = 'ADMIN')
  WITH CHECK (app_role() = 'ADMIN');

-- dispatch_trips
ALTER TABLE dispatch_trips ENABLE ROW LEVEL SECURITY;
CREATE POLICY trips_office_all ON dispatch_trips FOR ALL
  USING (app_role() = 'ADMIN' OR (app_role() IN ('MANAGER','COLLECTOR') AND office_id = app_office_id()))
  WITH CHECK (app_role() = 'ADMIN' OR (app_role() IN ('MANAGER','COLLECTOR') AND office_id = app_office_id()));

-- collection_records (scoped via parcel)
ALTER TABLE collection_records ENABLE ROW LEVEL SECURITY;
CREATE POLICY collections_office_all ON collection_records FOR ALL
  USING (
    app_role() = 'ADMIN'
    OR (app_role() IN ('MANAGER','COLLECTOR')
        AND EXISTS (SELECT 1 FROM parcels p WHERE p.id = parcel_id AND p.office_id = app_office_id()))
  )
  WITH CHECK (
    app_role() = 'ADMIN'
    OR (app_role() IN ('MANAGER','COLLECTOR')
        AND EXISTS (SELECT 1 FROM parcels p WHERE p.id = parcel_id AND p.office_id = app_office_id()))
  );

-- dispatch_parcels (scoped via parcel)
ALTER TABLE dispatch_parcels ENABLE ROW LEVEL SECURITY;
CREATE POLICY dispatch_parcels_office_all ON dispatch_parcels FOR ALL
  USING (
    app_role() = 'ADMIN'
    OR (app_role() IN ('MANAGER','COLLECTOR')
        AND EXISTS (SELECT 1 FROM parcels p WHERE p.id = parcel_id AND p.office_id = app_office_id()))
  )
  WITH CHECK (
    app_role() = 'ADMIN'
    OR (app_role() IN ('MANAGER','COLLECTOR')
        AND EXISTS (SELECT 1 FROM parcels p WHERE p.id = parcel_id AND p.office_id = app_office_id()))
  );

-- parcel_status_history (scoped via parcel)
ALTER TABLE parcel_status_history ENABLE ROW LEVEL SECURITY;
CREATE POLICY status_history_office_all ON parcel_status_history FOR ALL
  USING (
    app_role() = 'ADMIN'
    OR (app_role() IN ('MANAGER','COLLECTOR')
        AND EXISTS (SELECT 1 FROM parcels p WHERE p.id = parcel_id AND p.office_id = app_office_id()))
  )
  WITH CHECK (
    app_role() = 'ADMIN'
    OR (app_role() IN ('MANAGER','COLLECTOR')
        AND EXISTS (SELECT 1 FROM parcels p WHERE p.id = parcel_id AND p.office_id = app_office_id()))
  );

-- parcel_charge_corrections (scoped via parcel)
ALTER TABLE parcel_charge_corrections ENABLE ROW LEVEL SECURITY;
CREATE POLICY corrections_office_select ON parcel_charge_corrections FOR SELECT USING (
  app_role() = 'ADMIN'
  OR (app_role() IN ('MANAGER','COLLECTOR')
      AND EXISTS (SELECT 1 FROM parcels p WHERE p.id = parcel_id AND p.office_id = app_office_id()))
);
CREATE POLICY corrections_admin_insert ON parcel_charge_corrections FOR INSERT WITH CHECK (
  app_role() = 'ADMIN'
);

-- notification_logs (scoped via parcel)
ALTER TABLE notification_logs ENABLE ROW LEVEL SECURITY;
CREATE POLICY notif_office_select ON notification_logs FOR SELECT USING (
  app_role() = 'ADMIN'
  OR (app_role() IN ('MANAGER','COLLECTOR')
      AND EXISTS (SELECT 1 FROM parcels p WHERE p.id = parcel_id AND p.office_id = app_office_id()))
);
CREATE POLICY notif_admin_write ON notification_logs FOR ALL
  USING (app_role() = 'ADMIN')
  WITH CHECK (app_role() = 'ADMIN');

-- Ensure v_parcel_charges enforces the caller's RLS policies (PostgreSQL 15+ security_invoker)
ALTER VIEW v_parcel_charges SET (security_invoker = true);

-- =====================================================================
-- Pin search_path on all public functions & update grants for parcel_app
-- =====================================================================
DO $$
DECLARE f regprocedure;
BEGIN
  FOR f IN SELECT p.oid::regprocedure FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
            WHERE n.nspname = 'public'
              AND NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.objid = p.oid AND d.deptype = 'e')
  LOOP
    EXECUTE format('ALTER FUNCTION %s SET search_path = public, pg_temp', f);
  END LOOP;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'parcel_app') THEN
    GRANT SELECT ON v_parcel_charges TO parcel_app;
    GRANT EXECUTE ON FUNCTION record_login_failure(INTEGER, SMALLINT, INTEGER) TO parcel_app;
    GRANT EXECUTE ON FUNCTION record_login_success(INTEGER) TO parcel_app;
    GRANT EXECUTE ON FUNCTION app_office_id() TO parcel_app;
  END IF;
END $$;

COMMIT;
