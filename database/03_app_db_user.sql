-- 03_app_db_user.sql
-- The backend should NOT log in as the database owner. This makes a limited
-- login that can read and write data but cannot change the structure.
--   psql -d parcel_db -v app_pw='<strong password>' -f 03_app_db_user.sql

\if :{?app_pw}
\else
  \echo 'Missing -v app_pw=...'
  \quit
\endif

do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'parcel_app') then
    create role parcel_app login;
  end if;
end $$;
alter role parcel_app password :'app_pw';

grant usage on schema public to parcel_app;
grant select, insert, update, delete on all tables in schema public to parcel_app;
grant usage, select on all sequences in schema public to parcel_app;
grant execute on all functions in schema public to parcel_app;
-- tables added later by migrations get the same rights automatically
alter default privileges in schema public
  grant select, insert, update, delete on tables to parcel_app;
alter default privileges in schema public
  grant usage, select on sequences to parcel_app;
-- Since migration 0002: no deletes on business data, audit log is append-only by the owner.
revoke delete on all tables in schema public from parcel_app;
grant  delete on refresh_tokens, device_tokens, notifications, password_reset_otps to parcel_app;
alter default privileges in schema public revoke delete on tables from parcel_app;
do $$ begin
  if to_regclass('public.schema_migrations') is not null then
    revoke insert, update on audit_log, schema_migrations from parcel_app;
    revoke insert on office_tracking_counters from parcel_app;
  end if;
end $$;
