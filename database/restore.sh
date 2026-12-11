#!/usr/bin/env bash
# Restore into an EMPTY database. Usage:
#   ./restore.sh backups/file.dump postgresql://user@host/new_db
# After restoring on a fresh server, run 03_app_db_user.sql to create/grant parcel_app.
set -euo pipefail

dump_file="${1:?Usage: $0 <dump_file> <target_db_url>}"
target_url="${2:?Usage: $0 <dump_file> <target_db_url>}"

if [[ ! -f "$dump_file" ]]; then
  echo "Backup file not found: $dump_file" >&2
  exit 1
fi

pg_restore --single-transaction --no-owner --no-privileges --exit-on-error \
  --dbname="$target_url" "$dump_file"
echo "Restored $dump_file (run 03_app_db_user.sql if parcel_app needs grants)"
