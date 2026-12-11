\pset format unaligned
\pset tuples_only on
\echo === T19a Admin creates template (expect ok)
select as_user('ADMIN1');
insert into message_templates(name,status_id,channel,body,include_tracking_id) select 'Template A', id, 'SMS', 'Peramman Parcel {TRACKING_ID} is now {PARCEL_STATUS}. NO EXTRA CHARGES.', true from parcel_statuses where code='DELIVERED_HUB';
\echo === T19b Manager tries to send customer message (expect refused)
select as_user('M_PER');
insert into notification_logs(parcel_id,template_id,triggered_by,recipient_phone,message_text)
select p.id, t.id, 1, '+919000000099', 'msg' from parcels p, message_templates t where p.tracking_id='SVK_PER_000001' and t.name='Template A';
\echo === T19c Admin sends; recipient forced to receiver phone (expect ok, recipient +919222222222, triggered_by admin)
select as_user('ADMIN1');
insert into notification_logs(parcel_id,template_id,triggered_by,recipient_phone,message_text)
select p.id, t.id, 0, '+919000000099', 'Peramman Parcel SVK_PER_000001 is now Delivered to hub. NO EXTRA CHARGES.' from parcels p, message_templates t where p.tracking_id='SVK_PER_000001' and t.name='Template A';
select recipient_phone, triggered_by, delivery_status from notification_logs order by id;
