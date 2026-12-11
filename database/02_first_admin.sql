-- 02_first_admin.sql
-- Creates the very first Admin so nobody has to touch the database again.
-- After this, the Admin creates managers, collectors, shops, hubs, prices and
-- message templates from the app.
--
-- Run as the database OWNER like this (the hash is made by make_password_hash.py,
-- never type a plain password into this file):
--   psql -d parcel_db -v ON_ERROR_STOP=1 \
--        -v login_id='admin' -v phone='+919XXXXXXXXX' \
--        -v full_name='Admin' -v pw_hash='<hash>' -f 02_first_admin.sql

\if :{?login_id}
\else
  \echo 'Missing -v login_id=...'
  \quit 1
\endif
\if :{?phone}
\else
  \echo 'Missing -v phone=+91...'
  \quit 1
\endif
\if :{?full_name}
\else
  \echo 'Missing -v full_name=...'
  \quit 1
\endif
\if :{?pw_hash}
\else
  \echo 'Missing -v pw_hash=... (see make_password_hash.py)'
  \quit 1
\endif

INSERT INTO users (role_id, login_id, phone, full_name, password_hash)
SELECT r.id, :'login_id', :'phone', :'full_name', :'pw_hash'
  FROM roles r
 WHERE r.name = 'ADMIN';

SELECT id, login_id, full_name FROM users WHERE login_id = :'login_id';
