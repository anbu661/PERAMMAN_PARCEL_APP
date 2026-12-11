#!/usr/bin/env bash
# Daily backup. Usage:
#   DB_URL=postgresql://user@host/parcel_db ./backup.sh
# Prefer PGPASSFILE or ~/.pgpass instead of putting passwords in DB_URL.
# Optional off-site copy: set BACKUP_UPLOAD_CMD, e.g.:
#   BACKUP_UPLOAD_CMD='aws s3 cp "$1" s3://my-bucket/parcel-backups/ --sse AES256'
# Keeps the last 14 local files. Put it in cron, e.g.  0 2 * * * /path/backup.sh
set -euo pipefail
umask 077

: "${DB_URL:?set DB_URL}"
dir="${BACKUP_DIR:-./backups}"
mkdir -p "$dir"
chmod 700 "$dir"

f="$dir/parcel_$(date +%F_%H%M).dump"
pg_dump --format=custom --no-owner --file="$f" "$DB_URL"
chmod 600 "$f"

if [[ -n "${BACKUP_UPLOAD_CMD:-}" ]]; then
  bash -c "$BACKUP_UPLOAD_CMD" _ "$f"
  echo "Off-site backup uploaded: $f"
fi

ls -1t "$dir"/parcel_*.dump | tail -n +15 | xargs -r rm --
echo "Backup written: $f"
