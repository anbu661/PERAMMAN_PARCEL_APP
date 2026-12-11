#!/usr/bin/env bash
# One-command setup of a NEW database. Usage:
#   ADMIN_URL=postgresql://postgres@localhost/postgres ./install.sh parcel_db
# Prefer PGPASSFILE or ~/.pgpass instead of putting passwords in ADMIN_URL.
# Then run 02_first_admin.sql and 03_app_db_user.sql (see their headers).
set -euo pipefail

name="${1:?database name}"
: "${ADMIN_URL:?set ADMIN_URL}"

if [[ ! "$name" =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ ]]; then
  echo "Invalid database name: $name" >&2
  exit 1
fi

# Safely quote identifier via PostgreSQL format(%I)
psql "$ADMIN_URL" -v ON_ERROR_STOP=1 -v dbname="$name" \
  -c "SELECT format('CREATE DATABASE %I', :'dbname') \gexec"

# Preserve query string (e.g. ?sslmode=require) when replacing database name in URL
url_no_q="${ADMIN_URL%%\?*}"
url_q=""
if [[ "$ADMIN_URL" == *\?* ]]; then
  url_q="?${ADMIN_URL#*\?}"
fi
base="${url_no_q%/*}/${name}${url_q}"

psql "$base" -v ON_ERROR_STOP=1 -f 01_schema.sql

if [[ -d migrations ]]; then
  for m in migrations/*.sql; do
    [[ -e "$m" ]] || continue
    echo "Applying migration: $m"
    psql "$base" -v ON_ERROR_STOP=1 -f "$m"
  done
fi

psql "$base" -f 04_health_check.sql
