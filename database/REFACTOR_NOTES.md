# Schema v3: what changed and why

Scope: naming, data types, guardrails, delete rules and indexes, following the refactor guide.
Behaviour is unchanged except where a row says "behaviour".

## 1. Naming
| Before | After | Why |
|---|---|---|
| status_master | parcel_statuses | Plural, like every other table. Backend SQL updated. |
| system_settings.key / value | setting_key / setting_value | "key" and "value" were generic. |
| device_tokens.token | push_token | Says what the value is. |
| (qr_code) | uuid | See section 2. |

Kept on purpose: `description` and `location_text`. The APK and the backend API use these
names, so renaming them now would break the contract. Renaming them later is a planned change
that needs the app and backend updated together.

## 2. Data types
| Column | Before | After |
|---|---|---|
| offices.code | varchar(10) | varchar(3), must be A-Z x3 (PER, MPT, SPT) |
| users.email | varchar(150) | varchar(320) (RFC maximum), format checked |
| phone columns (users, receivers, shops, hubs, parcels, notifications) | varchar(20) | varchar(16), must match +91 and a 10-digit mobile starting 6-9 |
| refresh_tokens.token_hash, password_reset_otps.code_hash | varchar(128) | char(64), must be SHA-256 hex |
| parcels.qr_code | varchar(64) from md5(random()) | uuid from gen_random_uuid() (md5 of random() is not a secure source) |
| parcels.tracking_id | varchar(30) | varchar(24) |
| parcels.quantity, password_reset_otps.attempts | integer | smallint |
| dispatch_trips.vehicle_number | varchar(20) | varchar(15) |
| device_tokens.push_token | varchar(512) | varchar(256) |
| enum-like text columns | varchar(10 to 12) | sized to the longest allowed value |

Already correct, no change: money is numeric(10,2), weights and measures are numeric, all
timestamps are timestamptz, dates are date, times are time.

## 3. Guardrails added
- Names cannot be blank (users, receivers, shops, offices, sender and receiver names, categories, product types, templates, correction reasons).
- Format checks on login ID, email, shop code (SHP-XXX-nn), stage code, token hashes.
- Refresh tokens and OTPs: expiry must be after creation.
- Template names are unique.
- Charges and corrections: non-negative, and a correction must change the amount.

Behaviour change to confirm with the client: phone numbers are now stored only in +91 format.
Receivers or senders outside India would be refused. Confirm before go-live.

## 4. Delete behaviour
Every foreign key (50 total) has an explicit ON DELETE rule: 44 RESTRICT, 6 CASCADE.
CASCADE is used only for session and notification rows: role_permissions, refresh_tokens,
password_reset_otps, device_tokens, notifications. Business history is always RESTRICT.
Users are deactivated, never deleted.

## 5. Indexes
Every foreign key now has an index on its first column (checked with a catalogue query: none missing).
Added composite indexes for the screens that filter by two columns:
- parcels(office_id, current_status_id): Manager dashboard by stage
- parcels(assigned_collector_id, current_status_id): Collector "my parcels" list
The single-column assigned_collector_id index was dropped because the composite replaces it.

## 6. Comments and layout
Removed obvious comments. Kept comments that explain a rule or a pending client decision.
Keywords are uppercase. Columns are grouped: identifiers first, core data, then timestamps.

## 7. Corrections to earlier notes
- I first thought the v2 phone check was broken. It was not; my test was wrong. v2 accepted valid numbers.
- The v3 phone rule is stricter on purpose (see section 3), not a bug fix.

## 8. Verification
- Fresh install of 01_schema.sql on PostgreSQL 16: 30 tables, loads with no errors.
- The 25 behaviour tests run on the new schema. Expected refusals match their headings.
- The fixed message test (t19) passes.
- Backend test suite: 11 of 11 pass, against the new schema and backend v0.2.
- Not tested: concurrent bookings at scale, index speed on real data, backup over a network.

## 9. Backend changes (parcel-backend-v0_2.zip)
- Uses parcel_statuses.
- The booking insert uses DEFAULT for qr_code, so the placeholder is no longer an empty string.
- qr_code is returned as a string, since the database now returns a UUID.
- migrations/0001_init.sql replaced with v3. This is fine because nothing is deployed yet.
  Once a database is live, changes need numbered migrations, not an edited 0001.
