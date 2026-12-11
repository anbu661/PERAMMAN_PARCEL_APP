-- 04_health_check.sql  -  run after install; every line should look healthy.
\pset tuples_only on
\echo '--- tables (expect 30)'
select count(*) from information_schema.tables where table_schema='public' and table_type='BASE TABLE';
\echo '--- offices (expect PER, MPT, SPT)'
select string_agg(code, ', ' order by code) from offices;
\echo '--- roles'
select string_agg(name, ', ' order by id) from roles;
\echo '--- stages in order'
select string_agg(code, ' > ' order by sort_order) from parcel_statuses;
\echo '--- admin users (expect at least 1)'
select count(*) from users u join roles r on r.id=u.role_id where r.name='ADMIN';
\echo '--- still empty on purpose, waiting for Admin/client: price lists, hubs, shops'
select (select count(*) from pricing_configs) as price_lists,
       (select count(*) from hubs) as hubs,
       (select count(*) from crackers_shops) as shops;
