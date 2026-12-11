\pset format unaligned
\pset tuples_only on
\echo === T1 Manager PER books HUB parcel (expect SVK_PER_000001, 168.00, status ORDER_PLACED)
select as_user('M_PER');
insert into parcels(office_id,booked_by,entry_type,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_id,receiver_name,receiver_phone,quantity,length_cm,width_cm,height_cm,weight_kg,distance_km,description)
select o.id, m.id,'OFFICE_ENTRY','HUB',h.id,p.id,c.id,'Ravi Kumar Traders','+919876543210',r.id,'x','x',2,40,30,20,2,350,'Festival pack'
from offices o, users m, hubs h, product_types p, parcel_categories c, receivers r
where o.code='PER' and m.login_id='M_PER' and h.name like 'Madurai%' and c.name='Medium' and r.full_name='Arun Kumar';
select tracking_id, booked_charge, (select s.code from parcel_statuses s where s.id=current_status_id), length(qr_code::text) from parcels order by id;

\echo === T2 Manager MPT books OFFICE_ENTRY (expect SVK_MPT_000001 - its own sequence)
select as_user('M_MPT');
insert into parcels(office_id,booked_by,entry_type,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_id,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY','HUB',h.id,p.id,c.id,'Sender','+919876500000',r.id,'x','x',40,30,20,2,350
from offices o, users m, hubs h, product_types p, parcel_categories c, receivers r
where o.code='MPT' and m.login_id='M_MPT' and h.name like 'Madurai%' and c.name='Medium' and r.full_name='Arun Kumar';
select tracking_id from parcels where tracking_id like '%MPT%';

\echo === T3 Manager MPT books into PER office (expect refused)
insert into parcels(office_id,booked_by,entry_type,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY','HUB',h.id,p.id,c.id,'S','+919876543201','R','+919876543202',40,30,20,2,350
from offices o, users m, hubs h, product_types p, parcel_categories c
where o.code='PER' and m.login_id='M_MPT' and h.name like 'Madurai%' and c.name='Medium';

\echo === T4 Collector tries to book (expect refused)
select as_user('C_PER_A');
insert into parcels(office_id,booked_by,entry_type,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY','HUB',h.id,p.id,c.id,'S','+919876543201','R','+919876543202',40,30,20,2,350
from offices o, users m, hubs h, product_types p, parcel_categories c
where o.code='PER' and m.login_id='M_PER' and h.name like 'Madurai%' and c.name='Medium';

\echo === T5 Home delivery without address (expect refused) then with address (expect SVK_PER_000002)
select as_user('M_PER');
insert into parcels(office_id,booked_by,entry_type,destination_type,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY','HOME',p.id,c.id,'S','+919876543201','R','+919876543202',20,20,15,4,10 from offices o, users m, product_types p, parcel_categories c
where o.code='PER' and m.login_id='M_PER' and c.name='Medium';
insert into parcels(office_id,booked_by,entry_type,destination_type,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,delivery_address,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY','HOME',p.id,c.id,'S','+919876543201','Arun Kumar','+919222222222','Anna Nagar, Chennai',20,20,15,4,10
from offices o, users m, product_types p, parcel_categories c where o.code='PER' and m.login_id='M_PER' and c.name='Medium';
select tracking_id, destination_type from parcels where destination_type='HOME';

\echo === T6 SHOP_PICKUP without shop (expect refused) then with shop (expect SVK_PER_000003)
insert into parcels(office_id,booked_by,entry_type,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'SHOP_PICKUP','HUB',h.id,p.id,c.id,'S','+919876543201','R','+919876543202',40,30,20,2,350
from offices o, users m, hubs h, product_types p, parcel_categories c where o.code='PER' and m.login_id='M_PER' and h.name like 'Madurai%' and c.name='Medium';
insert into parcels(office_id,booked_by,entry_type,crackers_shop_id,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'SHOP_PICKUP',s.id,'HUB',h.id,p.id,c.id,'Test Shop PER','+919000000010','R','+919876543202',40,30,20,2,350
from offices o, users m, crackers_shops s, hubs h, product_types p, parcel_categories c
where o.code='PER' and m.login_id='M_PER' and s.shop_code='SHP-PER-01' and h.name like 'Madurai%' and c.name='Medium';
select tracking_id, entry_type from parcels where entry_type='SHOP_PICKUP';

\echo === T7 Weight above Medium limit 50 kg (expect refused)
insert into parcels(office_id,booked_by,entry_type,destination_type,hub_id,product_type_id,category_id,sender_name,sender_phone,receiver_name,receiver_phone,length_cm,width_cm,height_cm,weight_kg,distance_km)
select o.id, m.id,'OFFICE_ENTRY','HUB',h.id,p.id,c.id,'S','+919876543201','R','+919876543202',40,30,20,60,350
from offices o, users m, hubs h, product_types p, parcel_categories c where o.code='PER' and m.login_id='M_PER' and h.name like 'Madurai%' and c.name='Medium';

\echo === T8 Manager MPT tries to assign PER collector (expect refused)
select as_user('M_MPT');
update parcels set assigned_collector_id=(select id from users where login_id='C_PER_A'), assigned_at=now() where tracking_id='SVK_PER_000001';

\echo === T9 Manager PER assigns own collector (expect status ASSIGNED)
select as_user('M_PER');
update parcels set assigned_collector_id=(select id from users where login_id='C_PER_A'), assigned_at=now() where tracking_id='SVK_PER_000001';
select tracking_id, (select code from parcel_statuses where id=current_status_id), (select login_id from users where id=assigned_collector_id) from parcels where tracking_id='SVK_PER_000001';

\echo === T10 Manager tries to set PACKED (expect refused: Admin only)
update parcels set current_status_id=(select id from parcel_statuses where code='PACKED') where tracking_id='SVK_PER_000001';

\echo === T11 Admin sets PACKED (expect ok)
select as_user('ADMIN1');
update parcels set current_status_id=(select id from parcel_statuses where code='PACKED') where tracking_id='SVK_PER_000001';

\echo === T12 Collector B, not assigned, tries COLLECTED (expect refused)
select as_user('C_PER_B');
update parcels set current_status_id=(select id from parcel_statuses where code='COLLECTED') where tracking_id='SVK_PER_000001';

\echo === T13 Collector A skips to DISPATCHED (expect refused: transition)
select as_user('C_PER_A');
update parcels set current_status_id=(select id from parcel_statuses where code='DISPATCHED') where tracking_id='SVK_PER_000001';

\echo === T14 Collector A walks HUB parcel to Delivered to hub (expect all ok, scan location kept)
select as_scan('Sivakasi Collection Point', true);
update parcels set current_status_id=(select id from parcel_statuses where code='COLLECTED') where tracking_id='SVK_PER_000001';
select as_scan('Sivakasi Collection Point', true);
update parcels set current_status_id=(select id from parcel_statuses where code='DISPATCHED') where tracking_id='SVK_PER_000001';
select as_scan(null, false);
update parcels set current_status_id=(select id from parcel_statuses where code='IN_TRANSIT') where tracking_id='SVK_PER_000001';
update parcels set current_status_id=(select id from parcel_statuses where code='REACHED_HUB') where tracking_id='SVK_PER_000001';
update parcels set current_status_id=(select id from parcel_statuses where code='DELIVERED_HUB') where tracking_id='SVK_PER_000001';
select s.code, h.location_text, h.scanned_by_qr from parcel_status_history h join parcel_statuses s on s.id=h.status_id
 join parcels p on p.id=h.parcel_id where p.tracking_id='SVK_PER_000001' order by h.id;

\echo === T15 HOME parcel: Manager assigns, Admin packs, Collector runs HOME path; REACHED_HUB refused for HOME
select as_user('M_PER');
update parcels set assigned_collector_id=(select id from users where login_id='C_PER_A'), assigned_at=now() where tracking_id='SVK_PER_000002';
select as_user('ADMIN1');
update parcels set current_status_id=(select id from parcel_statuses where code='PACKED') where tracking_id='SVK_PER_000002';
select as_user('C_PER_A');
select as_scan('Sivakasi Collection Point', true);
update parcels set current_status_id=(select id from parcel_statuses where code='COLLECTED') where tracking_id='SVK_PER_000002';
update parcels set current_status_id=(select id from parcel_statuses where code='DISPATCHED') where tracking_id='SVK_PER_000002';
update parcels set current_status_id=(select id from parcel_statuses where code='IN_TRANSIT') where tracking_id='SVK_PER_000002';
select as_scan(null,false);
update parcels set current_status_id=(select id from parcel_statuses where code='REACHED_HUB') where tracking_id='SVK_PER_000002';
update parcels set current_status_id=(select id from parcel_statuses where code='OUT_FOR_DELIVERY') where tracking_id='SVK_PER_000002';
update parcels set current_status_id=(select id from parcel_statuses where code='DELIVERED') where tracking_id='SVK_PER_000002';
select s.code from parcel_status_history h join parcel_statuses s on s.id=h.status_id join parcels p on p.id=h.parcel_id where p.tracking_id='SVK_PER_000002' order by h.id;

\echo === T16 Edit weight / charge / receiver phone on booked parcel (expect refused)
select as_user('M_PER');
update parcels set weight_kg=1 where tracking_id='SVK_PER_000001';
update parcels set booked_charge=1 where tracking_id='SVK_PER_000001';
update parcels set receiver_phone='+919111111111' where tracking_id='SVK_PER_000001';

\echo === T17 Delete parcel (expect refused)
delete from parcels where tracking_id='SVK_PER_000001';

\echo === T18 Admin correction twice; booked charge unchanged; manager correction refused
select as_user('ADMIN1');
insert into parcel_charge_corrections(parcel_id,new_charge,reason,corrected_by,old_charge) select id,200,'Wrong distance',id,0 from parcels where tracking_id='SVK_PER_000001';
insert into parcel_charge_corrections(parcel_id,new_charge,reason,corrected_by,old_charge) select id,190,'Discount',id,0 from parcels where tracking_id='SVK_PER_000001';
select booked_charge, current_charge from v_parcel_charges where tracking_id='SVK_PER_000001';
select as_user('M_PER');
insert into parcel_charge_corrections(parcel_id,new_charge,reason,corrected_by,old_charge) select id,10,'x',id,0 from parcels where tracking_id='SVK_PER_000001';

\echo === T19 Customer message: Manager sends (expect refused); Admin sends to receiver (expect ok, recipient = receiver)
insert into message_templates(name,status_id,channel,body,include_tracking_id) select 'Template A', id, 'SMS', 'Peramman Parcel {TRACKING_ID} is now {PARCEL_STATUS}. NO EXTRA CHARGES.', true from parcel_statuses where code='DELIVERED_HUB';
insert into notification_logs(parcel_id,template_id,triggered_by,recipient_phone,message_text)
select p.id, t.id, 1, 'ignored', 'msg' from parcels p, message_templates t where p.tracking_id='SVK_PER_000001' and t.name='Template A';
select as_user('ADMIN1');
insert into notification_logs(parcel_id,template_id,triggered_by,recipient_phone,message_text)
select p.id, t.id, 0, 'ignored', 'Peramman Parcel SVK_PER_000001 is now Delivered to hub. NO EXTRA CHARGES.' from parcels p, message_templates t where p.tracking_id='SVK_PER_000001' and t.name='Template A';
select recipient_phone, triggered_by from notification_logs order by id;

\echo === T20 Admin-only data: Manager adds receiver (expect refused); Admin adds receiver (expect ok)
select as_user('M_PER');
insert into receivers(full_name,phone) values ('Blocked','+919333333333');
select as_user('ADMIN1');
insert into receivers(full_name,phone) values ('Admin Added','+919444444444');

\echo === T21 Admin-only shop: Manager registers shop (expect refused)
select as_user('M_PER');
insert into crackers_shops(shop_code,office_id,manager_id,name) select 'SHP-PER-99', o.id, m.id, 'Bad' from offices o, users m where o.code='PER' and m.login_id='M_PER';

\echo === T22 User rules: collector without Manager (expect refused); collector under MPT manager while in PER (expect refused)
select as_user('ADMIN1');
insert into users(role_id,office_id,login_id,phone,full_name,password_hash) select r.id,o.id,'C_NOMGR','+919000000099','No Manager','x' from roles r, offices o where r.name='COLLECTOR' and o.code='PER';
insert into users(role_id,office_id,manager_id,login_id,phone,full_name,password_hash) select r.id,o.id,m.id,'C_WRONG','+919000000098','Wrong','x' from roles r, offices o, users m where r.name='COLLECTOR' and o.code='PER' and m.login_id='M_MPT';

\echo === T23 Manager changes own password (expect ok); changes own role/office (expect refused)
select as_user('M_PER');
update users set password_hash='newhash' where login_id='M_PER';
update users set office_id=(select id from offices where code='MPT') where login_id='M_PER';

\echo === T24 Audit: rate change logged with old/new; no password hash in audit
select as_user('ADMIN1');
update rate_slabs set per_kg=12;
select table_name, action, old_value->>'per_kg', new_value->>'per_kg' from audit_log where table_name='rate_slabs' order by id desc limit 1;
select count(*) as audit_rows_with_password from audit_log where (old_value ? 'password_hash') or (new_value ? 'password_hash');

\echo === T25 Stage history cannot be deleted (expect refused)
delete from parcel_status_history;
