#!/usr/bin/env bash
# This script is installed at /var/lib/postgresql/my_backup.sh and run by user postgres.
set -euo pipefail
umask 077
DB_NAME="${1:-bank}"
if [[ "$DB_NAME" != "bank" ]]; then
  echo "Only the bank training database may be backed up by this script." >&2
  exit 1
fi
BACKUP_DIR="${BACKUP_DIR:-/var/lib/postgresql/bank_backups}"
mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"
TIMESTAMP="$(date -u +%Y%m%d_%H%M%S)"
BACKUP_FILE="$BACKUP_DIR/bank_${TIMESTAMP}.sql"
# Plain SQL: UNCOMPRESSED, human-readable, ready to submit.
# --create preserves the CREATE DATABASE statement and tablespace assignment.
# --inserts makes the included 20 customers easy to inspect.
pg_dump --dbname="$DB_NAME" --format=plain --create --no-owner --no-privileges \
  --inserts --column-inserts --file="$BACKUP_FILE"
if [[ ! -s "$BACKUP_FILE" ]]; then
  echo "Backup file is missing or empty: $BACKUP_FILE" >&2
  exit 1
fi
chmod 600 "$BACKUP_FILE"
printf '%s\n' "$BACKUP_FILE"
