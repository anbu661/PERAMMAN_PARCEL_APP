-- 0002_security_fixes.sql | PERAMMAN Parcel Service | applies on top of 01_schema.sql (v3)
-- Run as the database OWNER (not parcel_app). Take a backup first.
--   psql -d parcel_db -v ON_ERROR_STOP=1 -f migrations/0002_security_fixes.sql
--
-- What it fixes (see db_review.md for the full reasoning):
--   S1  Missing app.user_id no longer means "Admin". Only the schema owner (migrations, seeding,
--       the first-admin script) may write without a user. parcel_app without a user is refused.
--   S3  Deactivated users / roles lose their rights immediately.
--   S4  audit_log cannot be changed, deleted or forged by parcel_app.
--   S5  permissions / role_permissions are Admin-only and audited. collection_records, dispatch
--       and the tracking counters are protected.
--   S8  search_path pinned on every function; case-insensitive unique login_id / email;
--       the last active Admin cannot be removed.
--   D1  Tracking IDs no longer collide after 999,999; tracking_prefix format checked and kept.
--   D2  notification_logs.delivery_status can move PENDING -> SENT / FAILED (nothing else).
--   D4  Cancellation: own office only, not after a final stage, reason required, not mixed with a stage move.
--   D5  Collection only for SHOP_PICKUP, not cancelled, recorded as the acting Collector.
--   D7  Booking checks: shop active, verified and in the same office; product, category, office active.
--       OFFICE_ENTRY parcels may not carry a shop (now enforced both ways).
--   D9  Dispatch: trip Collector must be an active Collector of the trip office; parcel must match
--       the trip office and hub, be a HUB parcel, not cancelled.
--   D10 Charge corrections lock the parcel row and refuse cancelled parcels; corrected_by = acting user.
--       Price list chosen by India date (Asia/Kolkata), not server date.
--
-- Not changed here (waiting for the client, see SRS TBC list): quantity in pricing, who sets PACKED,
-- whether Manager/Collector may send customer messages, merged Manager/Collector role, RLS for reads.

BEGIN;

-- ---------- migration bookkeeping ----------
CREATE TABLE IF NOT EXISTS schema_migrations (
  version    VARCHAR(20) PRIMARY KEY,
  applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
INSERT INTO schema_migrations(version) VALUES ('0001'), ('0002');   -- fails (and rolls back) if 0002 already applied
-- 0001 is the base schema; ON CONFLICT is not used on purpose so a re-run stops here.

-- =====================================================================
-- S1 / S3: identity helpers
-- =====================================================================

-- True when the session runs as the schema owner (or a member of it): migrations, seeding, 02_first_admin.
-- parcel_app is never a member of the owner role, so it can never use this path.
CREATE FUNCTION app_is_owner() RETURNS BOOLEAN LANGUAGE sql STABLE AS
$$ SELECT pg_has_role(current_user, (SELECT relowner FROM pg_class WHERE oid = 'public.parcels'::regclass), 'MEMBER') $$;

-- Only active users with an active role count.
CREATE OR REPLACE FUNCTION app_role() RETURNS TEXT LANGUAGE PLPGSQL STABLE AS $$
DECLARE v TEXT;
BEGIN
  SELECT r.name INTO v FROM users u JOIN roles r ON r.id = u.role_id
   WHERE u.id = app_user_id() AND u.is_active AND r.is_active;
  RETURN v;
END $$;

-- Fails closed: no user is allowed only for the owner. A user must be an active Admin.
CREATE OR REPLACE FUNCTION require_admin() RETURNS void LANGUAGE PLPGSQL STABLE AS $$
BEGIN
  IF app_user_id() IS NULL THEN
    IF NOT app_is_owner() THEN RAISE EXCEPTION 'app.user_id is not set'; END IF;
  ELSIF app_role() IS DISTINCT FROM 'ADMIN' THEN
    RAISE EXCEPTION 'Only Admin can change this data';
  END IF;
END $$;

-- Any write by the app needs an active, known user.
CREATE FUNCTION require_user() RETURNS void LANGUAGE PLPGSQL STABLE AS $$
BEGIN
  IF app_user_id() IS NULL THEN
    IF NOT app_is_owner() THEN RAISE EXCEPTION 'app.user_id is not set'; END IF;
  ELSIF app_role() IS NULL THEN
    RAISE EXCEPTION 'User is not active';
  END IF;
END $$;

CREATE FUNCTION user_only() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN PERFORM require_user(); IF tg_op = 'DELETE' THEN RETURN old; END IF; RETURN new; END $$;

-- =====================================================================
-- Users: no silent bypass, last Admin kept, case-insensitive uniqueness
-- =====================================================================
CREATE OR REPLACE FUNCTION users_before_write() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE rname TEXT; mrole TEXT; moffice INTEGER;
BEGIN
  IF tg_op = 'UPDATE' AND app_user_id() = old.id AND app_role() IS NOT NULL AND app_role() <> 'ADMIN' THEN
    IF (to_jsonb(new) - 'password_hash' - 'updated_at') IS DISTINCT FROM (to_jsonb(old) - 'password_hash' - 'updated_at') THEN
      RAISE EXCEPTION 'Only Admin can change this user';
    END IF;
  ELSE
    PERFORM require_admin();
  END IF;
  SELECT name INTO rname FROM roles WHERE id = new.role_id;
  IF rname = 'ADMIN' THEN
    new.office_id := NULL; new.manager_id := NULL; new.access_scope := 'ALL';
  ELSIF rname = 'MANAGER' THEN
    IF new.office_id IS NULL THEN RAISE EXCEPTION 'Manager needs an office'; END IF;
    new.manager_id := NULL; new.access_scope := 'OFFICE';
  ELSIF rname = 'COLLECTOR' THEN
    IF new.office_id IS NULL OR new.manager_id IS NULL THEN
      RAISE EXCEPTION 'Collector needs an office and a Manager';
    END IF;
    SELECT r.name, m.office_id INTO mrole, moffice
      FROM users m JOIN roles r ON r.id = m.role_id WHERE m.id = new.manager_id AND m.is_active;
    IF mrole IS DISTINCT FROM 'MANAGER' OR moffice IS DISTINCT FROM new.office_id THEN
      RAISE EXCEPTION 'Collector''s Manager must be an active Manager of the same office';
    END IF;
    new.access_scope := 'OFFICE';
  ELSE
    RAISE EXCEPTION 'Unknown role %', rname;
  END IF;
  IF tg_op = 'INSERT' OR new.office_id IS DISTINCT FROM old.office_id THEN
    IF new.office_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM offices WHERE id = new.office_id AND is_active) THEN
      RAISE EXCEPTION 'Office is not active';
    END IF;
  END IF;
  new.updated_at := now();
  RETURN new;
END $$;

-- A Manager who still has active Collectors or shops cannot change office / role or be deactivated.
-- The last active Admin cannot be demoted or deactivated.
CREATE FUNCTION users_after_update() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM users u JOIN roles r ON r.id = u.role_id WHERE r.name = 'ADMIN' AND u.is_active) THEN
    RAISE EXCEPTION 'At least one active Admin must remain';
  END IF;
  IF (new.office_id IS DISTINCT FROM old.office_id OR new.role_id <> old.role_id OR (old.is_active AND NOT new.is_active))
     AND (EXISTS (SELECT 1 FROM users c WHERE c.manager_id = new.id AND c.is_active)
          OR EXISTS (SELECT 1 FROM crackers_shops s WHERE s.manager_id = new.id AND s.is_active)) THEN
    RAISE EXCEPTION 'Move this Manager''s Collectors and shops to another Manager first';
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER users_au AFTER UPDATE ON users FOR EACH ROW EXECUTE FUNCTION users_after_update();

CREATE UNIQUE INDEX users_login_id_lower_key ON users (lower(login_id));
CREATE UNIQUE INDEX users_email_lower_key    ON users (lower(email)) WHERE email IS NOT NULL;

-- Shops: Manager must also be active
CREATE OR REPLACE FUNCTION shops_check() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE r TEXT; o INTEGER;
BEGIN
  PERFORM require_admin();
  SELECT ro.name, u.office_id INTO r, o FROM users u JOIN roles ro ON ro.id = u.role_id
   WHERE u.id = new.manager_id AND u.is_active;
  IF r IS DISTINCT FROM 'MANAGER' OR o IS DISTINCT FROM new.office_id THEN
    RAISE EXCEPTION 'Shop Manager must be an active Manager of the same office';
  END IF;
  new.updated_at := now();
  RETURN new;
END $$;
CREATE TRIGGER t_admin_shops_delete BEFORE DELETE ON crackers_shops FOR EACH ROW EXECUTE FUNCTION admin_only();

-- =====================================================================
-- S5: unprotected tables
-- =====================================================================
CREATE TRIGGER t_admin_permissions BEFORE INSERT OR UPDATE OR DELETE ON permissions      FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_role_perms  BEFORE INSERT OR UPDATE OR DELETE ON role_permissions FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_user_tokens       BEFORE INSERT OR UPDATE OR DELETE ON refresh_tokens      FOR EACH ROW EXECUTE FUNCTION user_only();
CREATE TRIGGER t_user_devices      BEFORE INSERT OR UPDATE OR DELETE ON device_tokens       FOR EACH ROW EXECUTE FUNCTION user_only();
CREATE TRIGGER t_user_notes        BEFORE INSERT OR UPDATE OR DELETE ON notifications       FOR EACH ROW EXECUTE FUNCTION user_only();
-- password_reset_otps is written before login (no user yet), so it is not session-guarded.
-- Brute force is capped in the database instead:
ALTER TABLE password_reset_otps ADD CONSTRAINT otp_attempts_max CHECK (attempts <= 5);

-- Tracking counters: never go backwards, never deleted
CREATE FUNCTION counters_guard() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  IF tg_op = 'DELETE' THEN RAISE EXCEPTION 'Tracking counters cannot be deleted'; END IF;
  IF new.office_id <> old.office_id OR new.last_number < old.last_number THEN
    RAISE EXCEPTION 'Tracking counters can only go up';
  END IF;
  RETURN new;
END $$;
CREATE TRIGGER counters_bud BEFORE UPDATE OR DELETE ON office_tracking_counters
  FOR EACH ROW EXECUTE FUNCTION counters_guard();

-- tracking_prefix: short upper-case code, cannot be removed
ALTER TABLE system_settings ADD CONSTRAINT tracking_prefix_format
  CHECK (setting_key <> 'tracking_prefix' OR setting_value ~ '^[A-Z]{2,6}$');
CREATE FUNCTION settings_keep_required() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  IF old.setting_key IN ('tracking_prefix', 'company_name') THEN
    RAISE EXCEPTION 'Setting % is required and cannot be deleted or renamed', old.setting_key;
  END IF;
  IF tg_op = 'DELETE' THEN RETURN old; END IF;
  RETURN new;
END $$;
CREATE TRIGGER settings_keep BEFORE DELETE OR UPDATE OF setting_key ON system_settings
  FOR EACH ROW EXECUTE FUNCTION settings_keep_required();

-- Stage codes used by the triggers cannot be renamed or deactivated
CREATE FUNCTION statuses_keep_required() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  IF old.code IN ('ORDER_PLACED', 'ASSIGNED') AND (new.code <> old.code OR NOT new.is_active) THEN
    RAISE EXCEPTION 'Stage % is used by the booking rules and cannot be renamed or deactivated', old.code;
  END IF;
  RETURN new;
END $$;
CREATE TRIGGER statuses_keep BEFORE UPDATE ON parcel_statuses
  FOR EACH ROW EXECUTE FUNCTION statuses_keep_required();

-- No transition may leave a final stage
CREATE FUNCTION transitions_check() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM parcel_statuses WHERE id = new.from_status_id AND is_final) THEN
    RAISE EXCEPTION 'A final stage cannot move to another stage';
  END IF;
  RETURN new;
END $$;
CREATE TRIGGER transitions_final BEFORE INSERT OR UPDATE ON status_transitions
  FOR EACH ROW EXECUTE FUNCTION transitions_check();

-- =====================================================================
-- D7: entry type both ways
-- =====================================================================
ALTER TABLE parcels ADD CONSTRAINT parcels_shop_matches_entry
  CHECK ((entry_type = 'SHOP_PICKUP') = (crackers_shop_id IS NOT NULL));
ALTER TABLE parcels ADD CONSTRAINT parcels_chargeable_positive CHECK (chargeable_weight_kg > 0);

-- =====================================================================
-- D10: price list by India date
-- =====================================================================
CREATE OR REPLACE FUNCTION calc_parcel_charge(
  p_category INTEGER, p_l NUMERIC, p_w NUMERIC, p_h NUMERIC, p_weight NUMERIC, p_distance NUMERIC,
  out config_id INTEGER, out slab_id INTEGER, out chargeable NUMERIC, out charge NUMERIC, out breakdown JSONB)
LANGUAGE PLPGSQL STABLE AS $$
DECLARE c pricing_configs%rowtype; s rate_slabs%rowtype; vol NUMERIC := 0; raw NUMERIC; unrounded NUMERIC;
        today DATE := (now() AT TIME ZONE 'Asia/Kolkata')::date;
BEGIN
  SELECT * INTO c FROM pricing_configs
   WHERE effective_from <= today AND (effective_to IS NULL OR effective_to >= today)
   ORDER BY effective_from DESC LIMIT 1;
  IF NOT found THEN RAISE EXCEPTION 'No active price list. Admin must set one before booking.'; END IF;
  IF c.volumetric_divisor IS NOT NULL THEN vol := p_l * p_w * p_h / c.volumetric_divisor; END IF;
  chargeable := GREATEST(p_weight, vol);
  SELECT * INTO s FROM rate_slabs
   WHERE pricing_config_id = c.id AND (category_id IS NULL OR category_id = p_category)
     AND p_distance >= min_distance_km AND (max_distance_km IS NULL OR p_distance < max_distance_km)
     AND chargeable >= min_weight_kg  AND (max_weight_kg   IS NULL OR chargeable < max_weight_kg)
   ORDER BY (category_id IS NOT NULL) DESC, min_distance_km DESC, min_weight_kg DESC LIMIT 1;
  IF NOT found THEN
    RAISE EXCEPTION 'No rate slab covers distance % km and weight % kg', p_distance, chargeable;
  END IF;
  raw := s.base_charge + s.per_kg*chargeable + s.per_km*p_distance + s.per_kg_km*chargeable*p_distance;
  unrounded := GREATEST(raw, s.minimum_charge);
  charge := CASE c.rounding_mode
              WHEN 'UP'   THEN ceil(unrounded / c.rounding_step)  * c.rounding_step
              WHEN 'DOWN' THEN floor(unrounded / c.rounding_step) * c.rounding_step
              ELSE             round(unrounded / c.rounding_step) * c.rounding_step END;
  config_id := c.id; slab_id := s.id;
  breakdown := jsonb_build_object('actual_weight_kg', p_weight, 'volumetric_weight_kg', round(vol,3),
    'chargeable_weight_kg', chargeable, 'distance_km', p_distance, 'base', s.base_charge,
    'per_kg', s.per_kg, 'per_km', s.per_km, 'per_kg_km', s.per_kg_km, 'minimum_charge', s.minimum_charge,
    'before_rounding', round(unrounded,4), 'rounding_mode', c.rounding_mode, 'rounding_step', c.rounding_step,
    'final_charge', charge, 'price_date', today);
END $$;

-- =====================================================================
-- Booking (D1, D7, S1)
-- =====================================================================
CREATE OR REPLACE FUNCTION parcels_before_insert() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE cat parcel_categories%rowtype; rc receivers%rowtype; sh crackers_shops%rowtype; r record; n BIGINT;
        v_code TEXT; v_prefix TEXT; mr TEXT; mo INTEGER; s_first INTEGER; v_num TEXT;
BEGIN
  IF app_user_id() IS NULL THEN
    IF NOT app_is_owner() THEN RAISE EXCEPTION 'app.user_id is not set'; END IF;
  ELSE
    IF app_role() IS DISTINCT FROM 'MANAGER' THEN RAISE EXCEPTION 'Only an active Manager can register parcels'; END IF;
    IF app_user_id() <> new.booked_by THEN RAISE EXCEPTION 'booked_by must be the logged-in Manager'; END IF;
  END IF;
  SELECT ro.name, u.office_id INTO mr, mo FROM users u JOIN roles ro ON ro.id = u.role_id
   WHERE u.id = new.booked_by AND u.is_active;
  IF mr IS DISTINCT FROM 'MANAGER' THEN RAISE EXCEPTION 'booked_by must be an active Manager'; END IF;
  IF mo IS DISTINCT FROM new.office_id THEN RAISE EXCEPTION 'A Manager can only book into his own office'; END IF;
  IF NOT EXISTS (SELECT 1 FROM offices WHERE id = new.office_id AND is_active) THEN
    RAISE EXCEPTION 'Office is not active';
  END IF;

  SELECT * INTO cat FROM parcel_categories WHERE id = new.category_id AND is_active;
  IF NOT found THEN RAISE EXCEPTION 'Parcel category is not active'; END IF;
  IF NOT EXISTS (SELECT 1 FROM product_types WHERE id = new.product_type_id AND is_active) THEN
    RAISE EXCEPTION 'Product type is not active';
  END IF;
  IF cat.max_weight_kg IS NOT NULL AND new.weight_kg > cat.max_weight_kg THEN
    RAISE EXCEPTION '% kg is above the % limit of % kg', new.weight_kg, cat.name, cat.max_weight_kg;
  END IF;
  IF (cat.max_length_cm IS NOT NULL AND new.length_cm > cat.max_length_cm)
  OR (cat.max_width_cm  IS NOT NULL AND new.width_cm  > cat.max_width_cm)
  OR (cat.max_height_cm IS NOT NULL AND new.height_cm > cat.max_height_cm) THEN
    RAISE EXCEPTION 'Dimensions are above the % limit', cat.name;
  END IF;

  IF new.crackers_shop_id IS NOT NULL THEN
    SELECT * INTO sh FROM crackers_shops WHERE id = new.crackers_shop_id;
    IF NOT found OR NOT sh.is_active THEN RAISE EXCEPTION 'Crackers shop is not active'; END IF;
    IF sh.verification_status <> 'VERIFIED' THEN RAISE EXCEPTION 'Crackers shop % is not verified', sh.shop_code; END IF;
    IF sh.office_id <> new.office_id THEN RAISE EXCEPTION 'Crackers shop % belongs to another office', sh.shop_code; END IF;
  END IF;

  IF new.receiver_id IS NOT NULL THEN
    SELECT * INTO rc FROM receivers WHERE id = new.receiver_id AND is_active;
    IF NOT found THEN RAISE EXCEPTION 'Receiver is not registered by Admin'; END IF;
    new.receiver_name := rc.full_name; new.receiver_phone := rc.phone;
    IF new.destination_type = 'HOME' AND new.delivery_address IS NULL THEN new.delivery_address := rc.address; END IF;
  END IF;

  IF new.destination_type = 'HUB' AND NOT EXISTS (SELECT 1 FROM hubs WHERE id = new.hub_id AND is_active) THEN
    RAISE EXCEPTION 'Destination hub is not active';
  END IF;

  SELECT * INTO r FROM calc_parcel_charge(new.category_id, new.length_cm, new.width_cm, new.height_cm,
                                          new.weight_kg, new.distance_km);
  new.pricing_config_id := r.config_id; new.rate_slab_id := r.slab_id;
  new.chargeable_weight_kg := r.chargeable; new.booked_charge := r.charge; new.price_breakdown := r.breakdown;
  new.additional_charge := 0;

  UPDATE office_tracking_counters SET last_number = last_number + 1
   WHERE office_id = new.office_id RETURNING last_number INTO n;
  IF n IS NULL THEN RAISE EXCEPTION 'Office has no tracking counter'; END IF;
  SELECT code INTO v_code FROM offices WHERE id = new.office_id;
  SELECT setting_value INTO v_prefix FROM system_settings WHERE setting_key = 'tracking_prefix';
  IF v_prefix IS NULL THEN RAISE EXCEPTION 'Setting tracking_prefix is missing'; END IF;
  v_num := n::TEXT;
  IF length(v_num) < 6 THEN v_num := lpad(v_num, 6, '0'); END IF;   -- lpad alone would truncate 1000000 to 100000
  new.tracking_id := v_prefix || '_' || v_code || '_' || v_num;
  new.qr_code := gen_random_uuid();

  SELECT id INTO s_first FROM parcel_statuses WHERE code = 'ORDER_PLACED';
  new.current_status_id := s_first;
  new.booked_at := now();
  new.assigned_collector_id := NULL; new.assigned_at := NULL;
  new.cancelled_at := NULL; new.cancelled_by := NULL; new.cancel_reason := NULL;
  RETURN new;
END $$;

-- =====================================================================
-- Parcel updates (S1, S3, D4)
-- =====================================================================
CREATE OR REPLACE FUNCTION parcels_before_update() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE keep TEXT[] := ARRAY['current_status_id','assigned_collector_id','assigned_at',
                             'cancelled_at','cancelled_by','cancel_reason','updated_at'];
        s_order INTEGER := (SELECT id FROM parcel_statuses WHERE code = 'ORDER_PLACED');
        s_assigned INTEGER := (SELECT id FROM parcel_statuses WHERE code = 'ASSIGNED');
        uo INTEGER; v_role TEXT;
BEGIN
  IF (to_jsonb(new) - keep) IS DISTINCT FROM (to_jsonb(old) - keep) THEN
    RAISE EXCEPTION 'Booked parcels cannot be edited';
  END IF;
  IF old.cancelled_at IS NOT NULL THEN RAISE EXCEPTION 'Parcel % is cancelled', old.tracking_id; END IF;
  IF app_user_id() IS NULL THEN RAISE EXCEPTION 'app.user_id is not set'; END IF;
  v_role := app_role();
  IF v_role IS NULL THEN RAISE EXCEPTION 'User is not active'; END IF;
  SELECT office_id INTO uo FROM users WHERE id = app_user_id();

  -- Cancellation: on its own, Manager of the same office or Admin, before a final stage, with a reason
  IF new.cancelled_at IS NOT NULL OR new.cancelled_by IS NOT NULL OR new.cancel_reason IS NOT NULL THEN
    IF v_role NOT IN ('MANAGER','ADMIN') THEN RAISE EXCEPTION 'Only Manager or Admin can cancel'; END IF;
    IF v_role = 'MANAGER' AND uo IS DISTINCT FROM new.office_id THEN RAISE EXCEPTION 'Parcel is outside your office'; END IF;
    IF new.cancelled_by IS DISTINCT FROM app_user_id() THEN RAISE EXCEPTION 'cancelled_by must be you'; END IF;
    IF new.cancel_reason IS NULL OR btrim(new.cancel_reason) = '' THEN RAISE EXCEPTION 'A cancel reason is required'; END IF;
    IF EXISTS (SELECT 1 FROM parcel_statuses WHERE id = old.current_status_id AND is_final) THEN
      RAISE EXCEPTION 'A delivered parcel cannot be cancelled';
    END IF;
    IF new.current_status_id <> old.current_status_id
       OR new.assigned_collector_id IS DISTINCT FROM old.assigned_collector_id THEN
      RAISE EXCEPTION 'Cancel a parcel on its own, without other changes';
    END IF;
    new.cancelled_at := now();
    new.updated_at := now();
    RETURN new;
  END IF;

  -- Collector assignment: Manager of the parcel's office, to an active Collector listed under him
  IF new.assigned_collector_id IS DISTINCT FROM old.assigned_collector_id THEN
    IF v_role <> 'MANAGER' THEN RAISE EXCEPTION 'Only the Manager can assign a Collector'; END IF;
    IF uo IS DISTINCT FROM new.office_id THEN RAISE EXCEPTION 'Parcel is outside your office'; END IF;
    IF NOT EXISTS (SELECT 1 FROM users c JOIN roles r ON r.id = c.role_id
                    WHERE c.id = new.assigned_collector_id AND r.name = 'COLLECTOR'
                      AND c.manager_id = app_user_id() AND c.is_active) THEN
      RAISE EXCEPTION 'Collector is not listed under this Manager';
    END IF;
    IF old.current_status_id NOT IN (s_order, s_assigned) THEN
      RAISE EXCEPTION 'Collector can only be changed before collection';
    END IF;
    new.assigned_at := now();
    IF old.current_status_id = s_order THEN new.current_status_id := s_assigned; END IF;
  ELSIF new.assigned_at IS DISTINCT FROM old.assigned_at THEN
    RAISE EXCEPTION 'assigned_at is set by the database';
  END IF;

  -- Stage change
  IF new.current_status_id <> old.current_status_id THEN
    IF NOT EXISTS (SELECT 1 FROM status_roles sr JOIN roles r ON r.id = sr.role_id
                    WHERE sr.status_id = new.current_status_id AND r.name = v_role) THEN
      RAISE EXCEPTION 'Your role cannot set this stage';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM status_transitions t
                    WHERE t.from_status_id = old.current_status_id AND t.to_status_id = new.current_status_id
                      AND (t.applies_to = 'ANY' OR t.applies_to = new.destination_type)) THEN
      RAISE EXCEPTION 'This stage change is not allowed for this parcel';
    END IF;
    IF v_role IN ('MANAGER','COLLECTOR') AND uo IS DISTINCT FROM new.office_id THEN
      RAISE EXCEPTION 'Parcel is outside your office';
    END IF;
    IF v_role = 'COLLECTOR' AND new.assigned_collector_id IS DISTINCT FROM app_user_id() THEN
      RAISE EXCEPTION 'Parcel is not assigned to you';
    END IF;
  END IF;

  new.updated_at := now();
  RETURN new;
END $$;

-- =====================================================================
-- D5: collection records
-- =====================================================================
CREATE OR REPLACE FUNCTION collection_check() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  PERFORM require_user();
  IF app_user_id() IS NOT NULL THEN new.collected_by := app_user_id(); END IF;
  IF NOT EXISTS (SELECT 1 FROM parcels p WHERE p.id = new.parcel_id AND p.crackers_shop_id = new.crackers_shop_id
                  AND p.entry_type = 'SHOP_PICKUP' AND p.cancelled_at IS NULL
                  AND p.assigned_collector_id = new.collected_by) THEN
    RAISE EXCEPTION 'Collection must be recorded by the assigned Collector, for a live shop-pickup parcel of this shop';
  END IF;
  new.collected_at := now();
  RETURN new;
END $$;
CREATE TRIGGER collections_nochange BEFORE UPDATE OR DELETE ON collection_records
  FOR EACH ROW EXECUTE FUNCTION forbid_change();

-- =====================================================================
-- D9: dispatch
-- =====================================================================
CREATE FUNCTION trips_check() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE v_role TEXT; uo INTEGER;
BEGIN
  PERFORM require_user();
  IF tg_op = 'DELETE' THEN RAISE EXCEPTION 'Dispatch trips cannot be deleted'; END IF;
  IF NOT EXISTS (SELECT 1 FROM users c JOIN roles r ON r.id = c.role_id
                  WHERE c.id = new.collector_id AND r.name = 'COLLECTOR' AND c.is_active AND c.office_id = new.office_id) THEN
    RAISE EXCEPTION 'Trip Collector must be an active Collector of the trip office';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM hubs WHERE id = new.hub_id AND is_active) THEN
    RAISE EXCEPTION 'Destination hub is not active';
  END IF;
  v_role := app_role();
  IF v_role IN ('MANAGER','COLLECTOR') THEN
    SELECT office_id INTO uo FROM users WHERE id = app_user_id();
    IF uo IS DISTINCT FROM new.office_id THEN RAISE EXCEPTION 'Trip is outside your office'; END IF;
  END IF;
  RETURN new;
END $$;
CREATE TRIGGER trips_biud BEFORE INSERT OR UPDATE OR DELETE ON dispatch_trips
  FOR EACH ROW EXECUTE FUNCTION trips_check();

CREATE FUNCTION dispatch_parcels_check() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE t dispatch_trips%rowtype; p parcels%rowtype;
BEGIN
  PERFORM require_user();
  IF tg_op = 'DELETE' THEN RAISE EXCEPTION 'Dispatch rows cannot be deleted'; END IF;
  IF tg_op = 'UPDATE' THEN
    IF new.trip_id <> old.trip_id OR new.parcel_id <> old.parcel_id OR new.loaded_at <> old.loaded_at
       OR old.handed_over_at IS NOT NULL THEN
      RAISE EXCEPTION 'Only handed_over_at can be set, once';
    END IF;
  ELSE
    new.loaded_at := now();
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
  RETURN new;
END $$;
CREATE TRIGGER dispatch_parcels_biud BEFORE INSERT OR UPDATE OR DELETE ON dispatch_parcels
  FOR EACH ROW EXECUTE FUNCTION dispatch_parcels_check();

-- =====================================================================
-- D10: charge corrections
-- =====================================================================
CREATE OR REPLACE FUNCTION corrections_before_insert() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE v_booked NUMERIC; v_cancelled TIMESTAMPTZ;
BEGIN
  PERFORM require_admin();
  IF app_user_id() IS NULL THEN RAISE EXCEPTION 'app.user_id is not set'; END IF;
  SELECT booked_charge, cancelled_at INTO v_booked, v_cancelled FROM parcels WHERE id = new.parcel_id FOR UPDATE;
  IF NOT found THEN RAISE EXCEPTION 'Parcel % does not exist', new.parcel_id; END IF;
  IF v_cancelled IS NOT NULL THEN RAISE EXCEPTION 'Cancelled parcels cannot be corrected'; END IF;
  new.old_charge := COALESCE((SELECT new_charge FROM parcel_charge_corrections
                               WHERE parcel_id = new.parcel_id ORDER BY id DESC LIMIT 1), v_booked);
  new.corrected_by := app_user_id();
  new.corrected_at := now();
  RETURN new;
END $$;

-- =====================================================================
-- D2: notification delivery status
-- =====================================================================
CREATE FUNCTION notification_status_only() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  IF tg_op = 'DELETE' THEN RAISE EXCEPTION 'notification_logs rows cannot be deleted (history is kept)'; END IF;
  IF (to_jsonb(new) - 'delivery_status' - 'sent_at') IS DISTINCT FROM (to_jsonb(old) - 'delivery_status' - 'sent_at')
     OR old.delivery_status <> 'PENDING' OR new.delivery_status = 'PENDING' THEN
    RAISE EXCEPTION 'Only a PENDING message can be marked SENT or FAILED';
  END IF;
  IF new.delivery_status = 'SENT' AND new.sent_at = old.sent_at THEN new.sent_at := now(); END IF;
  RETURN new;
END $$;
DROP TRIGGER notif_nochange ON notification_logs;
CREATE TRIGGER notif_status BEFORE UPDATE OR DELETE ON notification_logs
  FOR EACH ROW EXECUTE FUNCTION notification_status_only();
COMMENT ON COLUMN notification_logs.sent_at IS 'Queued time while PENDING; set to the send time when marked SENT.';

-- =====================================================================
-- S4: audit log is append-only and written as owner
-- =====================================================================
ALTER FUNCTION audit_row() SECURITY DEFINER;
ALTER FUNCTION offices_after_insert() SECURITY DEFINER;   -- parcel_app has no INSERT on office_tracking_counters
CREATE TRIGGER audit_nochange BEFORE UPDATE OR DELETE ON audit_log
  FOR EACH ROW EXECUTE FUNCTION forbid_change();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON permissions      FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON role_permissions FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER UPDATE ON parcels                               FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT ON dispatch_trips                        FOR EACH ROW EXECUTE FUNCTION audit_row();

-- =====================================================================
-- S8: pin search_path on every function we own (extension functions excluded)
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

-- =====================================================================
-- Grants for parcel_app (only if it already exists; 03_app_db_user.sql repeats this)
-- =====================================================================
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'parcel_app') THEN
    REVOKE DELETE ON ALL TABLES IN SCHEMA public FROM parcel_app;
    GRANT  DELETE ON refresh_tokens, device_tokens, notifications, password_reset_otps TO parcel_app;
    REVOKE INSERT, UPDATE ON audit_log, schema_migrations FROM parcel_app;
    REVOKE INSERT ON office_tracking_counters FROM parcel_app;
    GRANT  SELECT ON schema_migrations TO parcel_app;
  END IF;
END $$;

COMMIT;
