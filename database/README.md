# PERAMMAN Parcel Service database (v3)

Run on an empty PostgreSQL 16 database, in this order:
1. install.sh (loads 01_schema.sql and runs 04_health_check.sql)
2. make_password_hash.py, then 02_first_admin.sql (creates the first Admin)
3. 03_app_db_user.sql (limited login for the backend)
4. backup.sh and restore.sh for backup and restore

Test files (never run on production): tests/test_only_v3.sql, tests/run_tests_v3.sql, tests/t19_fixed_v3.sql.
See REFACTOR_NOTES.md for what changed from v2 and why.
