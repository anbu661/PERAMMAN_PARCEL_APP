-- Tests for migration 0002. Run AFTER test_only_v3.sql, run_tests_v3.sql and 03_app_db_user.sql.
-- Each heading says what is expected. Refusals print ERROR lines; that is the pass condition.
\set ON_ERROR_STOP off
\pset format unaligned
\pset tuples_only on

\echo === N1 parcel_app with NO user: admin write refused (S1)
select set_config('app.user_id', '', false);
set role parcel_app;
update users set role_id = (select id from roles where name='ADMIN') where login_id='M_PER';
insert into hubs(name) values ('Sneaky hub');
\echo === N2 parcel_app with NO user: booking refused (S1)
insert into parcels(office_id,booked_by,entry_type,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY','HUB',h.id,p.id,c.id,'S','+919876543201','R','+919876543202',40,30,20,2,350
from offices o, users m, hubs h, product_types p, parcel_categories c where o.code='PER' and m.login_id='M_PER' and h.name like 'Madurai%' and c.name='Medium';
\echo === N3 parcel_app cannot delete or forge audit rows (S4)
delete from audit_log;
insert into audit_log(table_name, action) values ('x','INSERT');
\echo === N4 parcel_app cannot delete business rows (grants)
delete from receivers where full_name='Admin Added';
reset role;

\echo === N5 Deactivated Admin loses rights (S3): second admin deactivates ADMIN1 then ADMIN1 tries a write
select as_user('ADMIN1');
insert into users(role_id,login_id,phone,full_name,password_hash) select id,'ADMIN2','+919000000077','Second Admin','x' from roles where name='ADMIN';
select as_user('ADMIN2');
update users set is_active=false where login_id='ADMIN1';
select as_user('ADMIN1');
insert into hubs(name) values ('Should fail');
\echo === N6 Last active Admin cannot deactivate self (expect refused)
select as_user('ADMIN2');
update users set is_active=false where login_id='ADMIN2';

\echo === N7 OFFICE_ENTRY with a shop (expect refused, D7)
select as_user('M_PER');
insert into parcels(office_id,booked_by,entry_type,crackers_shop_id,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY',s.id,'HUB',h.id,p.id,c.id,'S','+919876543201','R','+919876543202',40,30,20,2,350
from offices o, users m, crackers_shops s, hubs h, product_types p, parcel_categories c
where o.code='PER' and m.login_id='M_PER' and s.shop_code='SHP-PER-01' and h.name like 'Madurai%' and c.name='Medium';

\echo === N8 Cancel: MPT manager on PER parcel refused; PER manager without reason refused; delivered parcel refused; valid cancel ok
select as_user('M_MPT');
update parcels set cancelled_by=app_user_id(), cancelled_at=now(), cancel_reason='x' where tracking_id='SVK_PER_000003';
select as_user('M_PER');
update parcels set cancelled_by=app_user_id(), cancelled_at=now() where tracking_id='SVK_PER_000003';
update parcels set cancelled_by=app_user_id(), cancelled_at=now(), cancel_reason='x' where tracking_id='SVK_PER_000001';
update parcels set cancelled_by=app_user_id(), cancelled_at=now(), cancel_reason='Customer withdrew' where tracking_id='SVK_PER_000003';
select tracking_id, cancel_reason from parcels where tracking_id='SVK_PER_000003';

\echo === N9 Notification status: PENDING -> SENT ok; SENT -> FAILED refused; text edit refused (D2)
update notification_logs set delivery_status='SENT' where id=(select min(id) from notification_logs);
select delivery_status from notification_logs order by id limit 1;
update notification_logs set delivery_status='FAILED' where id=(select min(id) from notification_logs);
update notification_logs set message_text='edited' where id=(select min(id) from notification_logs);

\echo === N10 Tracking counter cannot go backwards
update office_tracking_counters set last_number=0;

\echo === N11 Tracking ID past 999999 keeps all digits (expect SVK_PER_1000000)
reset role;
select set_config('app.user_id','',false);
update office_tracking_counters set last_number=999999 where office_id=(select id from offices where code='PER');
select as_user('M_PER');
insert into parcels(office_id,booked_by,entry_type,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY','HUB',h.id,p.id,c.id,'S','+919876543201','R','+919876543202',40,30,20,2,350
from offices o, users m, hubs h, product_types p, parcel_categories c where o.code='PER' and m.login_id='M_PER' and h.name like 'Madurai%' and c.name='Medium';
select tracking_id from parcels order by id desc limit 1;

\echo === N12 Bad tracking prefix refused
select as_user('ADMIN2');
update system_settings set setting_value='svk-very-long-prefix' where setting_key='tracking_prefix';

\echo === N13 Dispatch: trip with a Manager as collector refused; HOME parcel on hub trip refused; HUB parcel ok
select as_user('M_PER');
insert into dispatch_trips(office_id,hub_id,collector_id) select o.id,h.id,m.id from offices o, hubs h, users m where o.code='PER' and h.name like 'Madurai%' and m.login_id='M_PER';
insert into dispatch_trips(office_id,hub_id,collector_id,vehicle_number) select o.id,h.id,c.id,'TN67AB1234' from offices o, hubs h, users c where o.code='PER' and h.name like 'Madurai%' and c.login_id='C_PER_A';
insert into dispatch_parcels(trip_id,parcel_id) select max(t.id), (select id from parcels where tracking_id='SVK_PER_000002') from dispatch_trips t;
insert into dispatch_parcels(trip_id,parcel_id) select max(t.id), (select id from parcels where tracking_id='SVK_PER_000001') from dispatch_trips t;
select count(*) as loaded from dispatch_parcels;

\echo === N14 Correction on cancelled parcel refused
select as_user('ADMIN2');
insert into parcel_charge_corrections(parcel_id,new_charge,reason,corrected_by,old_charge) select id,1,'x',1,0 from parcels where tracking_id='SVK_PER_000003';

\echo === N15 Permissions table is Admin-only
select as_user('M_PER');
insert into permissions(code) values ('GRANT_ME_ALL');

\echo === N16 Case-insensitive login (expect refused)
select as_user('ADMIN2');
insert into users(role_id,login_id,phone,full_name,password_hash) select id,'admin2','+919000000066','Dup','x' from roles where name='ADMIN';
