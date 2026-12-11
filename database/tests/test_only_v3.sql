-- TEST DATA ONLY. Invented users, rates, shops, receivers. Never load in production.
\set ON_ERROR_STOP off
create or replace function as_user(p text) returns void language plpgsql as $$
begin perform set_config('app.user_id', coalesce((select id::text from users where login_id = p), ''), false); end $$;
create or replace function as_scan(loc text, scanned boolean) returns void language plpgsql as $$
begin perform set_config('app.scan_location', coalesce(loc,''), false);
      perform set_config('app.scanned', case when scanned then 'true' else 'false' end, false); end $$;

-- Seed (no session: allowed)
insert into users(role_id,login_id,email,phone,full_name,password_hash)
  select r.id,'ADMIN1','admin@test.local','+919000000001','Test Admin','x' from roles r where r.name='ADMIN';
insert into users(role_id,office_id,login_id,phone,full_name,password_hash)
  select r.id,o.id,x.l,x.p,x.n,'x' from roles r, offices o,
  (values ('M_PER','+919000000002','Test Manager PER','PER'),('M_MPT','+919000000003','Test Manager MPT','MPT')) x(l,p,n,oc)
  where r.name='MANAGER' and o.code=x.oc;
insert into users(role_id,office_id,manager_id,login_id,phone,full_name,password_hash)
  select r.id, m.office_id, m.id, x.l, x.p, x.n, 'x' from roles r, users m,
  (values ('C_PER_A','+919000000004','Test Collector A','M_PER'),('C_PER_B','+919000000005','Test Collector B','M_PER')) x(l,p,n,mg)
  where r.name='COLLECTOR' and m.login_id=x.mg;
insert into hubs(name,address) values ('Madurai Point Hub','42 West Masi Street, Madurai');
insert into product_types(name) values ('Crackers Box');
insert into crackers_shops(shop_code,office_id,manager_id,name,owner_name,phone,address,pickup_from,pickup_to,verification_status)
  select 'SHP-PER-01', o.id, m.id, 'Test Shop PER','Owner X','+919000000010','Sivakasi',time '09:00',time '18:00','VERIFIED'
  from offices o, users m where o.code='PER' and m.login_id='M_PER';
insert into receivers(full_name,phone,address) values ('Arun Kumar','+919222222222','Anna Nagar, Chennai');
insert into pricing_configs(name,effective_from,volumetric_divisor,created_by)
  select 'TEST price list', date '2020-01-01', 5000, id from users where login_id='ADMIN1';
insert into rate_slabs(pricing_config_id,base_charge,per_kg,per_km,minimum_charge)
  select id, 50, 10, 0.2, 0 from pricing_configs where name='TEST price list';
update parcel_categories set max_weight_kg=50, max_length_cm=120, max_width_cm=90, max_height_cm=90 where name='Medium';
