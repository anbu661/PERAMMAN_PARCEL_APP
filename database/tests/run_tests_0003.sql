-- Tests for migration 0003. Run AFTER run_tests_0002.sql (parcel_app already exists).
-- Refusals print ERROR lines; that is the pass condition.
\set ON_ERROR_STOP off
\pset format unaligned
\pset tuples_only on

\echo === P1 Re-dispatch: active duplicate refused; unload without reason refused; unload with reason ok; re-dispatch to trip 2 ok
select as_user('M_PER');
-- Create a second trip for PER -> Madurai
insert into dispatch_trips(office_id,hub_id,collector_id,vehicle_number)
select o.id,h.id,c.id,'TN67CD5678' from offices o, hubs h, users c
where o.code='PER' and h.name like 'Madurai%' and c.login_id='C_PER_A';
-- SVK_PER_000001 is already active on trip 1 -> inserting into trip 2 must fail
insert into dispatch_parcels(trip_id,parcel_id)
select max(t.id), (select id from parcels where tracking_id='SVK_PER_000001') from dispatch_trips t;
-- Unload without reason must fail
update dispatch_parcels set unloaded_at=now()
where parcel_id=(select id from parcels where tracking_id='SVK_PER_000001');
-- Unload with reason succeeds
update dispatch_parcels set unloaded_at=now(), unload_reason='Vehicle breakdown'
where parcel_id=(select id from parcels where tracking_id='SVK_PER_000001');
-- Re-dispatch onto trip 2 now succeeds
insert into dispatch_parcels(trip_id,parcel_id)
select max(t.id), (select id from parcels where tracking_id='SVK_PER_000001') from dispatch_trips t;
select count(*) as total_dispatch_rows_for_parcel1 from dispatch_parcels
where parcel_id=(select id from parcels where tracking_id='SVK_PER_000001');
-- Hand over on trip 2 succeeds, then further unload must fail
update dispatch_parcels set handed_over_at=now()
where trip_id=(select max(id) from dispatch_trips)
  and parcel_id=(select id from parcels where tracking_id='SVK_PER_000001');
update dispatch_parcels set unloaded_at=now(), unload_reason='Too late'
where trip_id=(select max(id) from dispatch_trips)
  and parcel_id=(select id from parcels where tracking_id='SVK_PER_000001');

\echo === P2 Login brute-force helpers (as parcel_app with no user)
select set_config('app.user_id', '', false);
set role parcel_app;
select attempts, locked_until is not null as is_locked from record_login_failure((select id from users where login_id='M_PER'), 3::smallint, 15);
select attempts, locked_until is not null as is_locked from record_login_failure((select id from users where login_id='M_PER'), 3::smallint, 15);
select attempts, locked_until is not null as is_locked from record_login_failure((select id from users where login_id='M_PER'), 3::smallint, 15);
select record_login_success((select id from users where login_id='M_PER'));
select failed_login_attempts, locked_until is null as unlocked from users where login_id='M_PER';

\echo === P3 Single active OTP per user (second unused OTP refused)
insert into password_reset_otps(user_id, channel, code_hash, expires_at)
select id, 'SMS', repeat('a', 64), now() + interval '10 minutes' from users where login_id='M_PER';
insert into password_reset_otps(user_id, channel, code_hash, expires_at)
select id, 'SMS', repeat('b', 64), now() + interval '10 minutes' from users where login_id='M_PER';

\echo === P4 Refresh token with device_id and platform + mobile version gates
select as_user('M_PER');
insert into refresh_tokens(user_id, token_hash, expires_at, device_id, platform)
select id, repeat('c', 64), now() + interval '30 days', 'pixel-8-abc', 'ANDROID' from users where login_id='M_PER';
select setting_key, setting_value from system_settings where setting_key in ('min_android_version','min_ios_version') order by setting_key;

\echo === P5 RLS read isolation as parcel_app
-- Unauthenticated sees 0 parcels and 0 rows in v_parcel_charges
select set_config('app.user_id', '', false);
select 'anon_parcels=' || count(*) from parcels;
select 'anon_view=' || count(*) from v_parcel_charges;

-- M_PER sees ONLY PER parcels (0 MPT parcels)
select as_user('M_PER');
select 'm_per_total=' || count(*), 'm_per_mpt=' || count(*) filter (where tracking_id like '%MPT%') from parcels;
select 'm_per_history_mpt=' || count(*) from parcel_status_history h join parcels p on p.id=h.parcel_id where p.tracking_id like '%MPT%';

-- M_MPT sees ONLY MPT parcels (0 PER parcels)
select as_user('M_MPT');
select 'm_mpt_total=' || count(*), 'm_mpt_per=' || count(*) filter (where tracking_id like '%PER%') from parcels;

-- ADMIN2 sees all parcels (both PER and MPT)
select as_user('ADMIN2');
select 'admin_total=' || count(*), 'admin_per=' || count(*) filter (where tracking_id like '%PER%'), 'admin_mpt=' || count(*) filter (where tracking_id like '%MPT%') from parcels;

-- M_PER booking through parcel_app works cleanly with RLS enabled
select as_user('M_PER');
insert into parcels(office_id,booked_by,entry_type,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY','HUB',h.id,p.id,c.id,'RLS Test','+919876543201','R','+919876543202',40,30,20,2,350
from offices o, users m, hubs h, product_types p, parcel_categories c
where o.code='PER' and m.login_id='M_PER' and h.name like 'Madurai%' and c.name='Medium';
select tracking_id from parcels order by id desc limit 1;

reset role;
