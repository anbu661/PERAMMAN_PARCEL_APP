-- PERAMMAN Parcel Service | PostgreSQL 16 | schema v3
-- Business rules that the database enforces (not the app):
--   * Booked parcels are locked. Only stage, collector, and cancellation may change.
--   * Stage moves follow the transition table and the setting role.
--   * Tracking IDs and charges are set by the database, never by the app.
--   * History tables (stage history, charge corrections, notifications) cannot be edited or deleted.
--   * Pending client: distance rule, price formula, rounding. Current pricing is a placeholder.
-- The app sets the acting user per request:
--   select set_config('app.user_id', '<users.id>', true)

BEGIN;
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- ---------- helpers ----------
CREATE FUNCTION app_user_id() RETURNS INTEGER LANGUAGE sql STABLE AS
$$ SELECT NULLIF(CURRENT_SETTING('app.user_id', true), '')::INTEGER $$;

CREATE FUNCTION app_role() RETURNS TEXT LANGUAGE PLPGSQL STABLE AS
$$ DECLARE v TEXT; BEGIN SELECT r.name INTO v FROM users u JOIN roles r ON r.id = u.role_id WHERE u.id = app_user_id(); RETURN v; END $$;

CREATE FUNCTION require_admin() RETURNS void LANGUAGE PLPGSQL STABLE AS $$
BEGIN
  IF app_user_id() IS NOT NULL AND app_role() IS DISTINCT FROM 'ADMIN' THEN
    RAISE EXCEPTION 'Only Admin can change this data';
  END IF;
END $$;

CREATE FUNCTION admin_only() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN PERFORM require_admin(); IF tg_op = 'DELETE' THEN RETURN old; END IF; RETURN new; END $$;

CREATE FUNCTION set_updated_at() RETURNS TRIGGER LANGUAGE PLPGSQL AS
$$ BEGIN new.updated_at := now(); RETURN new; END $$;

CREATE FUNCTION forbid_change() RETURNS TRIGGER LANGUAGE PLPGSQL AS
$$ BEGIN RAISE EXCEPTION '% rows cannot be % (history is kept)', tg_table_name, lower(tg_op); END $$;

-- ---------- access ----------
CREATE TABLE roles (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name        VARCHAR(50)  NOT NULL UNIQUE,
  is_active   BOOLEAN      NOT NULL DEFAULT true,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE permissions (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code        VARCHAR(60)  NOT NULL UNIQUE,
  description VARCHAR(200)
);

CREATE TABLE role_permissions (
  role_id       INTEGER NOT NULL REFERENCES roles(id)       ON DELETE CASCADE,
  permission_id INTEGER NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
  PRIMARY KEY (role_id, permission_id)
);
CREATE INDEX ON role_permissions(permission_id);

-- ---------- places ----------
CREATE TABLE offices (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code        VARCHAR(3)   NOT NULL UNIQUE CHECK (code ~ '^[A-Z]{3}$'),
  name        VARCHAR(100) NOT NULL CHECK (btrim(name) <> ''),
  address     VARCHAR(300),
  is_active   BOOLEAN      NOT NULL DEFAULT true,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE hubs (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name        VARCHAR(100) NOT NULL UNIQUE CHECK (btrim(name) <> ''),
  address     VARCHAR(300),
  phone       VARCHAR(16)  CHECK (phone ~ '^\+91[6-9][0-9]{9}$'),
  is_active   BOOLEAN      NOT NULL DEFAULT true,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- ---------- users (one role each) ----------
-- Users are deactivated, never deleted: every business row points back to them.
CREATE TABLE users (
  id            INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  role_id       INTEGER      NOT NULL REFERENCES roles(id)    ON DELETE RESTRICT,
  office_id     INTEGER               REFERENCES offices(id)  ON DELETE RESTRICT,
  manager_id    INTEGER               REFERENCES users(id)    ON DELETE RESTRICT,
  login_id      VARCHAR(40)  NOT NULL UNIQUE CHECK (login_id ~ '^[A-Za-z0-9_.]{3,40}$'),
  email         VARCHAR(320) UNIQUE CHECK (email IS NULL OR email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  phone         VARCHAR(16)  NOT NULL UNIQUE CHECK (phone ~ '^\+91[6-9][0-9]{9}$'),
  full_name     VARCHAR(100) NOT NULL CHECK (btrim(full_name) <> ''),
  password_hash VARCHAR(255) NOT NULL,
  access_scope  VARCHAR(6)   NOT NULL DEFAULT 'OFFICE' CHECK (access_scope IN ('ALL','OFFICE')),
  is_active     BOOLEAN      NOT NULL DEFAULT true,
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
  updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
  CHECK (manager_id IS NULL OR manager_id <> id)
);
CREATE INDEX ON users(role_id);
CREATE INDEX ON users(office_id);
CREATE INDEX ON users(manager_id);

CREATE TABLE refresh_tokens (
  id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     INTEGER     NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash  CHAR(64)    NOT NULL UNIQUE CHECK (token_hash ~ '^[0-9a-f]{64}$'),  -- SHA-256 hex
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at  TIMESTAMPTZ NOT NULL,
  revoked_at  TIMESTAMPTZ,
  CHECK (expires_at > created_at)
);
CREATE INDEX ON refresh_tokens(user_id);

CREATE TABLE password_reset_otps (
  id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     INTEGER      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  channel     VARCHAR(5)   NOT NULL CHECK (channel IN ('EMAIL','SMS')),
  code_hash   CHAR(64)     NOT NULL CHECK (code_hash ~ '^[0-9a-f]{64}$'),        -- SHA-256 hex
  attempts    SMALLINT     NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
  expires_at  TIMESTAMPTZ  NOT NULL,
  used_at     TIMESTAMPTZ,
  CHECK (expires_at > created_at)
);
CREATE INDEX ON password_reset_otps(user_id, created_at DESC);

CREATE TABLE device_tokens (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     INTEGER      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  push_token  VARCHAR(256) NOT NULL UNIQUE,
  platform    VARCHAR(7)   NOT NULL CHECK (platform IN ('ANDROID','IOS','WEB')),
  is_active   BOOLEAN      NOT NULL DEFAULT true,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX ON device_tokens(user_id);

CREATE TABLE notifications (
  id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     INTEGER      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title       VARCHAR(120) NOT NULL,
  body        VARCHAR(400),
  is_read     BOOLEAN      NOT NULL DEFAULT false,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX ON notifications(user_id, is_read);

CREATE TABLE system_settings (
  setting_key   VARCHAR(60)  PRIMARY KEY,
  setting_value VARCHAR(500) NOT NULL,
  updated_by    INTEGER      REFERENCES users(id) ON DELETE RESTRICT,
  updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX ON system_settings(updated_by);

-- ---------- receivers and shops (Admin registers) ----------
CREATE TABLE receivers (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  full_name   VARCHAR(100) NOT NULL CHECK (btrim(full_name) <> ''),
  phone       VARCHAR(16)  NOT NULL CHECK (phone ~ '^\+91[6-9][0-9]{9}$'),
  address     VARCHAR(300),
  is_active   BOOLEAN      NOT NULL DEFAULT true,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX ON receivers(phone);

CREATE TABLE crackers_shops (
  id                  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  shop_code           VARCHAR(20)  NOT NULL UNIQUE CHECK (shop_code ~ '^SHP-[A-Z]{3}-[0-9]{2,6}$'),
  office_id           INTEGER      NOT NULL REFERENCES offices(id) ON DELETE RESTRICT,
  manager_id          INTEGER      NOT NULL REFERENCES users(id)   ON DELETE RESTRICT,   -- one Manager per shop
  name                VARCHAR(100) NOT NULL CHECK (btrim(name) <> ''),
  owner_name          VARCHAR(100),
  phone               VARCHAR(16)  CHECK (phone ~ '^\+91[6-9][0-9]{9}$'),
  address             VARCHAR(300),
  pickup_from         TIME,
  pickup_to           TIME,
  verification_status VARCHAR(8)   NOT NULL DEFAULT 'PENDING' CHECK (verification_status IN ('PENDING','VERIFIED')),
  is_active           BOOLEAN      NOT NULL DEFAULT true,
  created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
  UNIQUE (office_id, name),
  CHECK (pickup_to IS NULL OR pickup_from IS NULL OR pickup_to > pickup_from)
);
CREATE INDEX ON crackers_shops(office_id);
CREATE INDEX ON crackers_shops(manager_id);

-- ---------- pricing and categories ----------
CREATE TABLE parcel_categories (
  id            INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name          VARCHAR(20)   NOT NULL UNIQUE CHECK (btrim(name) <> ''),   -- Small, Medium, Large
  max_length_cm NUMERIC(7,2)  CHECK (max_length_cm > 0),   -- null = no limit; client to confirm
  max_width_cm  NUMERIC(7,2)  CHECK (max_width_cm  > 0),
  max_height_cm NUMERIC(7,2)  CHECK (max_height_cm > 0),
  max_weight_kg NUMERIC(8,3)  CHECK (max_weight_kg > 0),
  is_active     BOOLEAN       NOT NULL DEFAULT true
);

CREATE TABLE product_types (
  id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name      VARCHAR(60) NOT NULL UNIQUE CHECK (btrim(name) <> ''),
  is_active BOOLEAN     NOT NULL DEFAULT true
);

CREATE TABLE pricing_configs (
  id                 INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name               VARCHAR(100) NOT NULL CHECK (btrim(name) <> ''),
  effective_from     DATE         NOT NULL,
  effective_to       DATE,
  volumetric_divisor NUMERIC(8,2) CHECK (volumetric_divisor > 0),   -- client to confirm
  rounding_mode      VARCHAR(7)   NOT NULL DEFAULT 'NEAREST' CHECK (rounding_mode IN ('NEAREST','UP','DOWN')),
  rounding_step      NUMERIC(6,2) NOT NULL DEFAULT 1 CHECK (rounding_step > 0),
  created_by         INTEGER      NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  created_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
  CHECK (effective_to IS NULL OR effective_to >= effective_from),
  EXCLUDE USING gist (daterange(effective_from, effective_to, '[]') WITH &&)   -- one price list per date
);
CREATE INDEX ON pricing_configs(created_by);

CREATE TABLE rate_slabs (
  id                INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pricing_config_id INTEGER       NOT NULL REFERENCES pricing_configs(id) ON DELETE RESTRICT,
  category_id       INTEGER                REFERENCES parcel_categories(id) ON DELETE RESTRICT,
  min_distance_km   NUMERIC(8,2)  NOT NULL DEFAULT 0 CHECK (min_distance_km >= 0),
  max_distance_km   NUMERIC(8,2),
  min_weight_kg     NUMERIC(8,3)  NOT NULL DEFAULT 0 CHECK (min_weight_kg >= 0),
  max_weight_kg     NUMERIC(8,3),
  base_charge       NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (base_charge >= 0),
  per_kg            NUMERIC(10,4) NOT NULL DEFAULT 0 CHECK (per_kg >= 0),
  per_km            NUMERIC(10,4) NOT NULL DEFAULT 0 CHECK (per_km >= 0),
  per_kg_km         NUMERIC(10,6) NOT NULL DEFAULT 0 CHECK (per_kg_km >= 0),
  minimum_charge    NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (minimum_charge >= 0),
  CHECK (max_distance_km IS NULL OR max_distance_km > min_distance_km),
  CHECK (max_weight_kg   IS NULL OR max_weight_kg   > min_weight_kg),
  EXCLUDE USING gist (
    pricing_config_id WITH =,
    (COALESCE(category_id, 0)) WITH =,
    numrange(min_distance_km, max_distance_km, '[)') WITH &&,
    numrange(min_weight_kg,   max_weight_kg,   '[)') WITH &&)
);
CREATE INDEX ON rate_slabs(pricing_config_id);
CREATE INDEX ON rate_slabs(category_id);

-- ---------- stages (configured by Admin) ----------
CREATE TABLE parcel_statuses (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code        VARCHAR(30)  NOT NULL UNIQUE CHECK (code ~ '^[A-Z_]+$'),
  label       VARCHAR(60)  NOT NULL,
  sort_order  INTEGER      NOT NULL DEFAULT 0,
  is_final    BOOLEAN      NOT NULL DEFAULT false,
  is_active   BOOLEAN      NOT NULL DEFAULT true
);

CREATE TABLE status_roles (                                  -- which role may SET a stage
  status_id INTEGER NOT NULL REFERENCES parcel_statuses(id) ON DELETE RESTRICT,
  role_id   INTEGER NOT NULL REFERENCES roles(id)           ON DELETE RESTRICT,
  PRIMARY KEY (status_id, role_id)
);
CREATE INDEX ON status_roles(role_id);

CREATE TABLE status_transitions (                            -- allowed moves
  from_status_id INTEGER     NOT NULL REFERENCES parcel_statuses(id) ON DELETE RESTRICT,
  to_status_id   INTEGER     NOT NULL REFERENCES parcel_statuses(id) ON DELETE RESTRICT,
  applies_to     VARCHAR(4)  NOT NULL DEFAULT 'ANY' CHECK (applies_to IN ('ANY','HUB','HOME')),
  PRIMARY KEY (from_status_id, to_status_id),
  CHECK (from_status_id <> to_status_id)
);
CREATE INDEX ON status_transitions(to_status_id);

CREATE TABLE office_tracking_counters (
  office_id   INTEGER PRIMARY KEY REFERENCES offices(id) ON DELETE RESTRICT,
  last_number BIGINT  NOT NULL DEFAULT 0 CHECK (last_number >= 0)
);

-- ---------- parcels ----------
CREATE TABLE parcels (
  id                    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tracking_id           VARCHAR(24)   NOT NULL UNIQUE,                    -- SVK_PER_000001
  qr_code               UUID          NOT NULL UNIQUE DEFAULT gen_random_uuid(),
  office_id             INTEGER       NOT NULL REFERENCES offices(id)              ON DELETE RESTRICT,
  entry_type            VARCHAR(12)   NOT NULL CHECK (entry_type IN ('OFFICE_ENTRY','SHOP_PICKUP')),
  destination_type      VARCHAR(4)    NOT NULL CHECK (destination_type IN ('HUB','HOME')),
  booked_by             INTEGER       NOT NULL REFERENCES users(id)                ON DELETE RESTRICT,
  crackers_shop_id      INTEGER                REFERENCES crackers_shops(id)       ON DELETE RESTRICT,
  hub_id                INTEGER                REFERENCES hubs(id)                 ON DELETE RESTRICT,
  receiver_id           INTEGER                REFERENCES receivers(id)            ON DELETE RESTRICT,
  product_type_id       INTEGER       NOT NULL REFERENCES product_types(id)        ON DELETE RESTRICT,
  category_id           INTEGER       NOT NULL REFERENCES parcel_categories(id)    ON DELETE RESTRICT,
  pricing_config_id     INTEGER       NOT NULL REFERENCES pricing_configs(id)      ON DELETE RESTRICT,
  rate_slab_id          INTEGER       NOT NULL REFERENCES rate_slabs(id)           ON DELETE RESTRICT,
  current_status_id     INTEGER       NOT NULL REFERENCES parcel_statuses(id)      ON DELETE RESTRICT,
  assigned_collector_id INTEGER                REFERENCES users(id)                ON DELETE RESTRICT,
  cancelled_by          INTEGER                REFERENCES users(id)                ON DELETE RESTRICT,
  sender_name           VARCHAR(100)  NOT NULL CHECK (btrim(sender_name) <> ''),
  sender_phone          VARCHAR(16)   NOT NULL CHECK (sender_phone ~ '^\+91[6-9][0-9]{9}$'),
  receiver_name         VARCHAR(100)  NOT NULL CHECK (btrim(receiver_name) <> ''),
  receiver_phone        VARCHAR(16)   NOT NULL CHECK (receiver_phone ~ '^\+91[6-9][0-9]{9}$'),
  delivery_address      VARCHAR(300),
  description           VARCHAR(300),
  quantity              SMALLINT      NOT NULL DEFAULT 1 CHECK (quantity > 0),
  length_cm             NUMERIC(7,2)  NOT NULL CHECK (length_cm > 0),
  width_cm              NUMERIC(7,2)  NOT NULL CHECK (width_cm  > 0),
  height_cm             NUMERIC(7,2)  NOT NULL CHECK (height_cm > 0),
  weight_kg             NUMERIC(8,3)  NOT NULL CHECK (weight_kg > 0),
  distance_km           NUMERIC(8,2)  NOT NULL CHECK (distance_km >= 0),   -- pending client
  chargeable_weight_kg  NUMERIC(8,3)  NOT NULL,
  booked_charge         NUMERIC(10,2) NOT NULL CHECK (booked_charge >= 0),
  additional_charge     NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (additional_charge >= 0),
  price_breakdown       JSONB         NOT NULL,
  assigned_at           TIMESTAMPTZ,
  cancelled_at          TIMESTAMPTZ,
  cancel_reason         VARCHAR(200),
  booked_at             TIMESTAMPTZ   NOT NULL DEFAULT now(),
  updated_at            TIMESTAMPTZ   NOT NULL DEFAULT now(),
  CHECK ((assigned_collector_id IS NULL) = (assigned_at IS NULL)),
  CHECK ((cancelled_at IS NULL) = (cancelled_by IS NULL)),
  CHECK ((destination_type = 'HUB'  AND hub_id IS NOT NULL)
      OR (destination_type = 'HOME' AND hub_id IS NULL AND delivery_address IS NOT NULL)),
  CHECK (entry_type = 'OFFICE_ENTRY' OR crackers_shop_id IS NOT NULL)
);
CREATE INDEX ON parcels(office_id, booked_at DESC);
CREATE INDEX ON parcels(office_id, current_status_id);
CREATE INDEX ON parcels(assigned_collector_id, current_status_id);
CREATE INDEX ON parcels(current_status_id);
CREATE INDEX ON parcels(booked_by);
CREATE INDEX ON parcels(crackers_shop_id);
CREATE INDEX ON parcels(hub_id);
CREATE INDEX ON parcels(receiver_id);
CREATE INDEX ON parcels(product_type_id);
CREATE INDEX ON parcels(category_id);
CREATE INDEX ON parcels(pricing_config_id);
CREATE INDEX ON parcels(rate_slab_id);
CREATE INDEX ON parcels(cancelled_by);
CREATE INDEX ON parcels(receiver_phone);
CREATE INDEX ON parcels(sender_phone);

CREATE TABLE collection_records (
  id                 BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  parcel_id          BIGINT      NOT NULL UNIQUE REFERENCES parcels(id)        ON DELETE RESTRICT,
  crackers_shop_id   INTEGER     NOT NULL REFERENCES crackers_shops(id)        ON DELETE RESTRICT,
  collected_by       INTEGER     NOT NULL REFERENCES users(id)                 ON DELETE RESTRICT,
  responsible_person VARCHAR(100),
  remarks            VARCHAR(300),
  collected_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ON collection_records(crackers_shop_id);
CREATE INDEX ON collection_records(collected_by);

CREATE TABLE parcel_status_history (
  id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  parcel_id     BIGINT       NOT NULL REFERENCES parcels(id)            ON DELETE RESTRICT,
  status_id     INTEGER      NOT NULL REFERENCES parcel_statuses(id)    ON DELETE RESTRICT,
  changed_by    INTEGER      NOT NULL REFERENCES users(id)              ON DELETE RESTRICT,
  location_text VARCHAR(120),                                           -- scan location
  scanned_by_qr BOOLEAN      NOT NULL DEFAULT false,
  remarks       VARCHAR(300),
  changed_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX ON parcel_status_history(parcel_id, changed_at);
CREATE INDEX ON parcel_status_history(status_id);
CREATE INDEX ON parcel_status_history(changed_by);

CREATE TABLE parcel_charge_corrections (
  id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  parcel_id    BIGINT        NOT NULL REFERENCES parcels(id) ON DELETE RESTRICT,
  old_charge   NUMERIC(10,2) NOT NULL CHECK (old_charge >= 0),
  new_charge   NUMERIC(10,2) NOT NULL CHECK (new_charge >= 0),
  reason       VARCHAR(300)  NOT NULL CHECK (btrim(reason) <> ''),
  corrected_by INTEGER       NOT NULL REFERENCES users(id)  ON DELETE RESTRICT,
  corrected_at TIMESTAMPTZ   NOT NULL DEFAULT now(),
  CHECK (new_charge <> old_charge)
);
CREATE INDEX ON parcel_charge_corrections(parcel_id);
CREATE INDEX ON parcel_charge_corrections(corrected_by);

CREATE TABLE dispatch_trips (
  id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  office_id       INTEGER     NOT NULL REFERENCES offices(id) ON DELETE RESTRICT,
  hub_id          INTEGER     NOT NULL REFERENCES hubs(id)    ON DELETE RESTRICT,
  collector_id    INTEGER     NOT NULL REFERENCES users(id)   ON DELETE RESTRICT,
  origin_location VARCHAR(120),
  vehicle_number  VARCHAR(15),
  trip_reference  VARCHAR(50),
  departed_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ON dispatch_trips(office_id, departed_at DESC);
CREATE INDEX ON dispatch_trips(hub_id);
CREATE INDEX ON dispatch_trips(collector_id);

CREATE TABLE dispatch_parcels (
  trip_id        BIGINT      NOT NULL REFERENCES dispatch_trips(id) ON DELETE RESTRICT,
  parcel_id      BIGINT      NOT NULL UNIQUE REFERENCES parcels(id) ON DELETE RESTRICT,
  loaded_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  handed_over_at TIMESTAMPTZ,
  PRIMARY KEY (trip_id, parcel_id)
);

-- ---------- customer messages (Admin only, receiver only) ----------
CREATE TABLE message_templates (
  id                  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name                VARCHAR(60)  NOT NULL UNIQUE CHECK (btrim(name) <> ''),
  status_id           INTEGER      NOT NULL REFERENCES parcel_statuses(id) ON DELETE RESTRICT,
  channel             VARCHAR(8)   NOT NULL CHECK (channel IN ('SMS','WHATSAPP')),
  body                VARCHAR(600) NOT NULL CHECK (btrim(body) <> ''),
  include_tracking_id BOOLEAN      NOT NULL DEFAULT false,
  is_active           BOOLEAN      NOT NULL DEFAULT true
);
CREATE INDEX ON message_templates(status_id);

CREATE TABLE notification_logs (
  id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  parcel_id       BIGINT       NOT NULL REFERENCES parcels(id)           ON DELETE RESTRICT,
  template_id     INTEGER      NOT NULL REFERENCES message_templates(id) ON DELETE RESTRICT,
  triggered_by    INTEGER      NOT NULL REFERENCES users(id)             ON DELETE RESTRICT,
  recipient_phone VARCHAR(16)  NOT NULL,
  message_text    VARCHAR(800) NOT NULL,
  delivery_status VARCHAR(7)   NOT NULL DEFAULT 'PENDING' CHECK (delivery_status IN ('PENDING','SENT','FAILED')),
  sent_at         TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX ON notification_logs(parcel_id);
CREATE INDEX ON notification_logs(template_id);
CREATE INDEX ON notification_logs(triggered_by);

-- ---------- audit ----------
CREATE TABLE audit_log (
  id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id    INTEGER      REFERENCES users(id) ON DELETE RESTRICT,
  table_name VARCHAR(60)  NOT NULL,
  record_id  VARCHAR(40),
  action     VARCHAR(6)   NOT NULL CHECK (action IN ('INSERT','UPDATE','DELETE')),
  old_value  JSONB,
  new_value  JSONB,
  created_at TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX ON audit_log(table_name, record_id);
CREATE INDEX ON audit_log(user_id);
CREATE INDEX ON audit_log(created_at DESC);

-- =====================================================================
-- RULES
-- =====================================================================

-- A user may change only their own password. Everything else needs Admin.
CREATE FUNCTION users_before_write() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE rname TEXT; mrole TEXT; moffice INTEGER;
BEGIN
  IF tg_op = 'UPDATE' AND app_user_id() = old.id AND app_role() IS DISTINCT FROM 'ADMIN' THEN
    IF (to_jsonb(new) - 'password_hash' - 'updated_at') IS DISTINCT FROM (to_jsonb(old) - 'password_hash' - 'updated_at') THEN
      RAISE EXCEPTION 'Only Admin can change this user';
    END IF;
  ELSIF tg_op = 'INSERT' OR app_user_id() IS NOT NULL THEN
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
      FROM users m JOIN roles r ON r.id = m.role_id WHERE m.id = new.manager_id;
    IF mrole IS DISTINCT FROM 'MANAGER' OR moffice IS DISTINCT FROM new.office_id THEN
      RAISE EXCEPTION 'Collector''s Manager must be a Manager of the same office';
    END IF;
    new.access_scope := 'OFFICE';
  END IF;
  new.updated_at := now();
  RETURN new;
END $$;
CREATE TRIGGER users_bw BEFORE INSERT OR UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION users_before_write();

CREATE FUNCTION shops_check() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE r TEXT; o INTEGER;
BEGIN
  PERFORM require_admin();
  SELECT ro.name, u.office_id INTO r, o FROM users u JOIN roles ro ON ro.id = u.role_id WHERE u.id = new.manager_id;
  IF r IS DISTINCT FROM 'MANAGER' OR o IS DISTINCT FROM new.office_id THEN
    RAISE EXCEPTION 'Shop Manager must be a Manager of the same office';
  END IF;
  new.updated_at := now();
  RETURN new;
END $$;
CREATE TRIGGER shops_bw BEFORE INSERT OR UPDATE ON crackers_shops
  FOR EACH ROW EXECUTE FUNCTION shops_check();

-- Admin-only reference data
CREATE TRIGGER t_admin_offices     BEFORE INSERT OR UPDATE OR DELETE ON offices             FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_hubs        BEFORE INSERT OR UPDATE OR DELETE ON hubs                FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_receivers   BEFORE INSERT OR UPDATE OR DELETE ON receivers           FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_categories  BEFORE INSERT OR UPDATE OR DELETE ON parcel_categories   FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_products    BEFORE INSERT OR UPDATE OR DELETE ON product_types       FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_pricing     BEFORE INSERT OR UPDATE OR DELETE ON pricing_configs     FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_slabs       BEFORE INSERT OR UPDATE OR DELETE ON rate_slabs          FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_statuses    BEFORE INSERT OR UPDATE OR DELETE ON parcel_statuses     FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_sroles      BEFORE INSERT OR UPDATE OR DELETE ON status_roles        FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_transitions BEFORE INSERT OR UPDATE OR DELETE ON status_transitions  FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_templates   BEFORE INSERT OR UPDATE OR DELETE ON message_templates   FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_settings    BEFORE INSERT OR UPDATE OR DELETE ON system_settings     FOR EACH ROW EXECUTE FUNCTION admin_only();
CREATE TRIGGER t_admin_roles       BEFORE INSERT OR UPDATE OR DELETE ON roles               FOR EACH ROW EXECUTE FUNCTION admin_only();

CREATE TRIGGER t_upd BEFORE UPDATE ON offices         FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER t_upd BEFORE UPDATE ON hubs            FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER t_upd BEFORE UPDATE ON receivers       FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER t_upd BEFORE UPDATE ON system_settings FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Price calculation. PLACEHOLDER until the client gives the real formula.
CREATE FUNCTION calc_parcel_charge(
  p_category INTEGER, p_l NUMERIC, p_w NUMERIC, p_h NUMERIC, p_weight NUMERIC, p_distance NUMERIC,
  out config_id INTEGER, out slab_id INTEGER, out chargeable NUMERIC, out charge NUMERIC, out breakdown JSONB)
LANGUAGE PLPGSQL STABLE AS $$
DECLARE c pricing_configs%rowtype; s rate_slabs%rowtype; vol NUMERIC := 0; raw NUMERIC; unrounded NUMERIC;
BEGIN
  SELECT * INTO c FROM pricing_configs
   WHERE effective_from <= CURRENT_DATE AND (effective_to IS NULL OR effective_to >= CURRENT_DATE)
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
    'final_charge', charge);
END $$;

-- Booking: Manager only, own office only. The database sets tracking ID, QR, charge and first stage.
CREATE FUNCTION parcels_before_insert() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE cat parcel_categories%rowtype; rc receivers%rowtype; r record; n BIGINT;
        v_code TEXT; v_prefix TEXT; mr TEXT; mo INTEGER; s_first INTEGER;
BEGIN
  IF app_user_id() IS NOT NULL THEN
    IF app_role() IS DISTINCT FROM 'MANAGER' THEN RAISE EXCEPTION 'Only a Manager can register parcels'; END IF;
    IF app_user_id() <> new.booked_by THEN RAISE EXCEPTION 'booked_by must be the logged-in Manager'; END IF;
  END IF;
  SELECT ro.name, u.office_id INTO mr, mo FROM users u JOIN roles ro ON ro.id = u.role_id WHERE u.id = new.booked_by;
  IF mr IS DISTINCT FROM 'MANAGER' THEN RAISE EXCEPTION 'booked_by must be a Manager'; END IF;
  IF mo IS DISTINCT FROM new.office_id THEN RAISE EXCEPTION 'A Manager can only book into his own office'; END IF;

  SELECT * INTO cat FROM parcel_categories WHERE id = new.category_id;
  IF cat.max_weight_kg IS NOT NULL AND new.weight_kg > cat.max_weight_kg THEN
    RAISE EXCEPTION '% kg is above the % limit of % kg', new.weight_kg, cat.name, cat.max_weight_kg;
  END IF;
  IF (cat.max_length_cm IS NOT NULL AND new.length_cm > cat.max_length_cm)
  OR (cat.max_width_cm  IS NOT NULL AND new.width_cm  > cat.max_width_cm)
  OR (cat.max_height_cm IS NOT NULL AND new.height_cm > cat.max_height_cm) THEN
    RAISE EXCEPTION 'Dimensions are above the % limit', cat.name;
  END IF;

  IF new.receiver_id IS NOT NULL THEN
    SELECT * INTO rc FROM receivers WHERE id = new.receiver_id AND is_active;
    IF NOT found THEN RAISE EXCEPTION 'Receiver is not registered by Admin'; END IF;
    new.receiver_name := rc.full_name; new.receiver_phone := rc.phone;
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
  new.tracking_id := v_prefix || '_' || v_code || '_' || lpad(n::TEXT, 6, '0');
  new.qr_code := gen_random_uuid();

  SELECT id INTO s_first FROM parcel_statuses WHERE code = 'ORDER_PLACED';
  new.current_status_id := s_first;
  new.booked_at := now();
  new.assigned_collector_id := NULL; new.assigned_at := NULL;
  new.cancelled_at := NULL; new.cancelled_by := NULL; new.cancel_reason := NULL;
  RETURN new;
END $$;
CREATE TRIGGER parcels_bi BEFORE INSERT ON parcels
  FOR EACH ROW EXECUTE FUNCTION parcels_before_insert();

CREATE FUNCTION parcels_after_insert() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  INSERT INTO parcel_status_history(parcel_id, status_id, changed_by, location_text, scanned_by_qr)
  VALUES (new.id, new.current_status_id, new.booked_by,
          NULLIF(CURRENT_SETTING('app.scan_location', true), ''),
          COALESCE(CURRENT_SETTING('app.scanned', true), '') = 'true');
  RETURN new;
END $$;
CREATE TRIGGER parcels_ai AFTER INSERT ON parcels
  FOR EACH ROW EXECUTE FUNCTION parcels_after_insert();

-- Locked after booking. Allowed: stage, collector assignment, cancellation (Manager or Admin).
CREATE FUNCTION parcels_before_update() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE keep TEXT[] := ARRAY['current_status_id','assigned_collector_id','assigned_at',
                             'cancelled_at','cancelled_by','cancel_reason','updated_at'];
        s_order INTEGER := (SELECT id FROM parcel_statuses WHERE code = 'ORDER_PLACED');
        s_assigned INTEGER := (SELECT id FROM parcel_statuses WHERE code = 'ASSIGNED');
        uo INTEGER;
BEGIN
  IF (to_jsonb(new) - keep) IS DISTINCT FROM (to_jsonb(old) - keep) THEN
    RAISE EXCEPTION 'Booked parcels cannot be edited';
  END IF;
  IF old.cancelled_at IS NOT NULL THEN RAISE EXCEPTION 'Parcel % is cancelled', old.tracking_id; END IF;

  -- Collector assignment: only the parcel's Manager, only to a Collector under that Manager
  IF new.assigned_collector_id IS DISTINCT FROM old.assigned_collector_id THEN
    IF app_role() IS DISTINCT FROM 'MANAGER' THEN RAISE EXCEPTION 'Only the Manager can assign a Collector'; END IF;
    SELECT office_id INTO uo FROM users WHERE id = app_user_id();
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
  END IF;

  -- Stage change: role must be allowed to set it, transition must be allowed, office and assignment checked
  IF new.current_status_id <> old.current_status_id THEN
    IF app_user_id() IS NULL THEN RAISE EXCEPTION 'app.user_id is not set'; END IF;
    IF NOT EXISTS (SELECT 1 FROM status_roles sr JOIN users u ON u.role_id = sr.role_id
                    WHERE sr.status_id = new.current_status_id AND u.id = app_user_id()) THEN
      RAISE EXCEPTION 'Your role cannot set this stage';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM status_transitions t
                    WHERE t.from_status_id = old.current_status_id AND t.to_status_id = new.current_status_id
                      AND (t.applies_to = 'ANY' OR t.applies_to = new.destination_type)) THEN
      RAISE EXCEPTION 'This stage change is not allowed for this parcel';
    END IF;
    IF app_role() IN ('MANAGER','COLLECTOR') THEN
      SELECT office_id INTO uo FROM users WHERE id = app_user_id();
      IF uo IS DISTINCT FROM new.office_id THEN RAISE EXCEPTION 'Parcel is outside your office'; END IF;
    END IF;
    IF app_role() = 'COLLECTOR' AND new.assigned_collector_id IS DISTINCT FROM app_user_id() THEN
      RAISE EXCEPTION 'Parcel is not assigned to you';
    END IF;
  END IF;

  -- Cancellation: Manager or Admin only, recorded by the same user
  IF new.cancelled_at IS NOT NULL AND old.cancelled_at IS NULL THEN
    IF app_role() NOT IN ('MANAGER','ADMIN') THEN RAISE EXCEPTION 'Only Manager or Admin can cancel'; END IF;
    IF new.cancelled_by IS DISTINCT FROM app_user_id() THEN RAISE EXCEPTION 'cancelled_by must be you'; END IF;
  END IF;

  new.updated_at := now();
  RETURN new;
END $$;
CREATE TRIGGER parcels_bu BEFORE UPDATE ON parcels
  FOR EACH ROW EXECUTE FUNCTION parcels_before_update();

CREATE FUNCTION parcels_after_update() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  IF new.current_status_id <> old.current_status_id THEN
    INSERT INTO parcel_status_history(parcel_id, status_id, changed_by, location_text, scanned_by_qr)
    VALUES (new.id, new.current_status_id, app_user_id(),
            NULLIF(CURRENT_SETTING('app.scan_location', true), ''),
            COALESCE(CURRENT_SETTING('app.scanned', true), '') = 'true');
  END IF;
  RETURN new;
END $$;
CREATE TRIGGER parcels_au AFTER UPDATE ON parcels
  FOR EACH ROW EXECUTE FUNCTION parcels_after_update();
CREATE TRIGGER parcels_nodelete BEFORE DELETE ON parcels
  FOR EACH ROW EXECUTE FUNCTION forbid_change();

-- Collection: only the Collector assigned to that parcel, and only at its shop
CREATE FUNCTION collection_check() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM parcels p WHERE p.id = new.parcel_id AND p.crackers_shop_id = new.crackers_shop_id
                  AND p.assigned_collector_id = new.collected_by) THEN
    RAISE EXCEPTION 'Collection must be recorded by the assigned Collector for this shop';
  END IF;
  RETURN new;
END $$;
CREATE TRIGGER collections_bi BEFORE INSERT ON collection_records
  FOR EACH ROW EXECUTE FUNCTION collection_check();

-- Charge correction: Admin only. Old charge is taken from the latest known charge.
CREATE FUNCTION corrections_before_insert() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN
  PERFORM require_admin();
  IF app_user_id() IS NULL THEN RAISE EXCEPTION 'app.user_id is not set'; END IF;
  SELECT COALESCE((SELECT new_charge FROM parcel_charge_corrections WHERE parcel_id = new.parcel_id ORDER BY id DESC LIMIT 1),
                  (SELECT booked_charge FROM parcels WHERE id = new.parcel_id))
    INTO new.old_charge;
  RETURN new;
END $$;
CREATE TRIGGER corrections_bi BEFORE INSERT ON parcel_charge_corrections
  FOR EACH ROW EXECUTE FUNCTION corrections_before_insert();
CREATE TRIGGER correct_nochange BEFORE UPDATE OR DELETE ON parcel_charge_corrections
  FOR EACH ROW EXECUTE FUNCTION forbid_change();
CREATE TRIGGER history_nochange BEFORE UPDATE OR DELETE ON parcel_status_history
  FOR EACH ROW EXECUTE FUNCTION forbid_change();

CREATE VIEW v_parcel_charges AS
SELECT p.id AS parcel_id, p.tracking_id, p.booked_charge,
       COALESCE((SELECT c.new_charge FROM parcel_charge_corrections c WHERE c.parcel_id = p.id ORDER BY c.id DESC LIMIT 1),
                p.booked_charge) AS current_charge
  FROM parcels p;

-- Customer messages: Admin only, always to the receiver of that parcel
CREATE FUNCTION notification_before_insert() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE ph VARCHAR(16);
BEGIN
  IF app_user_id() IS NULL OR app_role() IS DISTINCT FROM 'ADMIN' THEN
    RAISE EXCEPTION 'Only Admin can send customer messages';
  END IF;
  SELECT receiver_phone INTO ph FROM parcels WHERE id = new.parcel_id;
  new.recipient_phone := ph;
  new.triggered_by := app_user_id();
  RETURN new;
END $$;
CREATE TRIGGER notif_bi BEFORE INSERT ON notification_logs
  FOR EACH ROW EXECUTE FUNCTION notification_before_insert();
CREATE TRIGGER notif_nochange BEFORE UPDATE OR DELETE ON notification_logs
  FOR EACH ROW EXECUTE FUNCTION forbid_change();

-- Each new office gets its own tracking counter
CREATE FUNCTION offices_after_insert() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
BEGIN INSERT INTO office_tracking_counters(office_id) VALUES (new.id); RETURN new; END $$;
CREATE TRIGGER offices_ai AFTER INSERT ON offices
  FOR EACH ROW EXECUTE FUNCTION offices_after_insert();

-- Audit. Password hashes are never copied.
CREATE FUNCTION audit_row() RETURNS TRIGGER LANGUAGE PLPGSQL AS $$
DECLARE o JSONB := CASE WHEN tg_op <> 'INSERT' THEN to_jsonb(old) - 'password_hash' END;
        n JSONB := CASE WHEN tg_op <> 'DELETE' THEN to_jsonb(new) - 'password_hash' END;
BEGIN
  INSERT INTO audit_log(user_id, table_name, record_id, action, old_value, new_value)
  VALUES (app_user_id(), tg_table_name, COALESCE(COALESCE(n, o)->>'id', COALESCE(n, o)->>'setting_key'), tg_op, o, n);
  RETURN NULL;
END $$;
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON users
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON roles
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON offices
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON hubs
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON crackers_shops
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON receivers
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON parcel_categories
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON product_types
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON pricing_configs
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON rate_slabs
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON parcel_statuses
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON status_roles
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON status_transitions
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON message_templates
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT OR UPDATE OR DELETE ON system_settings
  FOR EACH ROW EXECUTE FUNCTION audit_row();
CREATE TRIGGER audit AFTER INSERT ON parcel_charge_corrections
  FOR EACH ROW EXECUTE FUNCTION audit_row();

-- =====================================================================
-- STARTING DATA (no prices, users, hubs or shops)
-- =====================================================================
INSERT INTO roles(name) VALUES ('ADMIN'), ('MANAGER'), ('COLLECTOR');
INSERT INTO offices(code, name) VALUES ('PER','PER Office'), ('MPT','MPT Office'), ('SPT','SPT Office');
INSERT INTO system_settings(setting_key, setting_value) VALUES ('tracking_prefix','SVK'), ('company_name','PERAMMAN PARCEL SERVICE');
INSERT INTO parcel_categories(name) VALUES ('Small'), ('Medium'), ('Large');

INSERT INTO parcel_statuses(code, label, sort_order, is_final) VALUES
  ('ORDER_PLACED',    'Order placed',                 1, false),
  ('ASSIGNED',        'Assigned to collector',        2, false),
  ('PACKED',          'Shop confirmed and packed',    3, false),
  ('COLLECTED',       'Collected from shop',          4, false),
  ('DISPATCHED',      'Dispatched (QR scanned)',      5, false),
  ('IN_TRANSIT',      'In transit',                   6, false),
  ('REACHED_HUB',     'Reached destination hub',      7, false),
  ('DELIVERED_HUB',   'Delivered to hub',             8, true),
  ('OUT_FOR_DELIVERY','Out for delivery',             9, false),
  ('DELIVERED',       'Delivered / completed',       10, true);

INSERT INTO status_roles(status_id, role_id)
SELECT s.id, r.id FROM (VALUES
  ('ASSIGNED','MANAGER'), ('ORDER_PLACED','MANAGER'),
  ('PACKED','ADMIN'),
  ('COLLECTED','COLLECTOR'), ('DISPATCHED','COLLECTOR'), ('IN_TRANSIT','COLLECTOR'),
  ('REACHED_HUB','COLLECTOR'), ('DELIVERED_HUB','COLLECTOR'),
  ('OUT_FOR_DELIVERY','COLLECTOR'), ('DELIVERED','COLLECTOR')) x(st, rn)
JOIN parcel_statuses s ON s.code = x.st JOIN roles r ON r.name = x.rn;

INSERT INTO status_transitions(from_status_id, to_status_id, applies_to)
SELECT f.id, t.id, x.ap FROM (VALUES
  ('ORDER_PLACED','ASSIGNED','ANY'), ('ASSIGNED','PACKED','ANY'), ('PACKED','COLLECTED','ANY'),
  ('COLLECTED','DISPATCHED','ANY'), ('DISPATCHED','IN_TRANSIT','ANY'),
  ('IN_TRANSIT','REACHED_HUB','HUB'), ('REACHED_HUB','DELIVERED_HUB','HUB'),
  ('IN_TRANSIT','OUT_FOR_DELIVERY','HOME'), ('OUT_FOR_DELIVERY','DELIVERED','HOME')) x(f, t, ap)
JOIN parcel_statuses f ON f.code = x.f JOIN parcel_statuses t ON t.code = x.t;

-- =====================================================================
-- COMMENTS (only where the rule is not obvious from the name)
-- =====================================================================
COMMENT ON TABLE users IS 'One role per person. Deactivate, never delete: business rows reference users.';
COMMENT ON column users.manager_id IS 'Collectors only: the Manager they are listed under.';
COMMENT ON TABLE crackers_shops IS 'Shops registered by Admin. Each shop has exactly one Manager.';
COMMENT ON TABLE parcels IS 'Locked after booking, except stage, Collector and cancellation.';
COMMENT ON column parcels.destination_type IS 'HUB = another district hub. HOME = Chennai door delivery by the Collector.';
COMMENT ON column parcels.distance_km IS 'PENDING CLIENT: how distance is entered or derived.';
COMMENT ON column parcels.booked_charge IS 'Set by the database at booking. Later changes go to parcel_charge_corrections.';
COMMENT ON TABLE parcel_status_history IS 'Every stage change with who and when. Never edited or deleted.';
COMMENT ON TABLE status_transitions IS 'applies_to limits a move to HUB or HOME parcels.';
COMMENT ON TABLE notification_logs IS 'Customer messages. Admin only. Always sent to the parcel receiver.';

COMMIT;
