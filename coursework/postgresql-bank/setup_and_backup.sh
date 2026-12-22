#!/usr/bin/env bash
# Run on Ubuntu / Linux / WSL with PostgreSQL installed. Uses sudo for setup.
# Does not delete or overwrite an existing bank database.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
for cmd in sudo psql pg_dump; do
  command -v "$cmd" >/dev/null || { echo "Missing $cmd. Install PostgreSQL + sudo." >&2; exit 1; }
done
sudo -v
# The MySQL source mentions mkdir /bank, but the explicit target is /data/bank.
# The directory must exist and belong to postgres before tablespace creation.
sudo install -d -o postgres -g postgres -m 0700 /data/bank
if ! sudo -u postgres psql -X -At -d postgres -c    "SELECT 1 FROM pg_tablespace WHERE spcname='tbl_bank'" | grep -qx 1; then
  sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d postgres     -c "CREATE TABLESPACE tbl_bank LOCATION '/data/bank';"
fi
if ! sudo -u postgres psql -X -At -d postgres -c    "SELECT 1 FROM pg_database WHERE datname='bank'" | grep -qx 1; then
  sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d postgres     -c "CREATE DATABASE bank WITH TEMPLATE = template1 TABLESPACE = tbl_bank;"
fi
if ! sudo -u postgres psql -X -At -d bank    -c "SELECT to_regclass('public.customer') IS NOT NULL" | grep -qx t; then
  sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d bank < 01_schema.sql
  sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d bank < 02_demo_data.sql
else
  echo 'Existing bank tables detected; preserving them instead of re-importing.'
fi
sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d bank < 03_checks.sql
sudo install -o postgres -g postgres -m 0750 my_backup.sh /var/lib/postgresql/my_backup.sh
sudo install -d -o postgres -g postgres -m 0700 /var/lib/postgresql/bank_backups
# Register one daily cron job for the postgres account, without duplicates.
CRON_LINE='15 10 * * * /var/lib/postgresql/my_backup.sh bank >> /var/lib/postgresql/bank_backups/cron.log 2>&1'
if ! (sudo -u postgres crontab -l 2>/dev/null || true) | grep -Fqx "$CRON_LINE"; then
  (sudo -u postgres crontab -l 2>/dev/null || true; printf '%s\n' "$CRON_LINE") |     sudo -u postgres crontab -
fi
# Run once immediately to obtain an authentic PostgreSQL pg_dump file.
BACKUP_FILE="$(sudo -u postgres /var/lib/postgresql/my_backup.sh bank)"
mkdir -p submission
sudo cat "$BACKUP_FILE" > submission/bank_backup.sql
chmod 600 submission/bank_backup.sql
(sudo -u postgres crontab -l 2>/dev/null || true) > submission/crontab_postgres.txt
sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d bank < 03_checks.sql > submission/kontroll.txt 2>&1
printf 'Authentic uncompressed backup: %s\n' "$(pwd)/submission/bank_backup.sql"
printf 'Cron evidence: %s\n' "$(pwd)/submission/crontab_postgres.txt"
printf 'Checks evidence: %s\n' "$(pwd)/submission/kontroll.txt"
