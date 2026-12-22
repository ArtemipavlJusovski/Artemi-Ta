#!/usr/bin/env bash
# Intended only for isolated GitHub Actions runners.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == "true" ]] || { echo "Isolated CI runner required"; exit 1; }
cd "$(dirname "${BASH_SOURCE[0]}")"
sudo systemctl start postgresql
sudo systemctl start cron
sudo -u postgres pg_isready
sudo -u postgres psql -X -At -d postgres -c 'SELECT version();'
bash setup_and_backup.sh
# Capture the original data for exact restore comparison.
sudo -u postgres psql -X -At -d bank -c "COPY (SELECT row_to_json(c)::text FROM customer c ORDER BY idcode) TO STDOUT" > submission/customer_before.txt
sudo -u postgres psql -X -At -d bank -c "COPY (SELECT row_to_json(a)::text FROM account a ORDER BY account_number) TO STDOUT" > submission/account_before.txt
# Exercise the exact same backup script via cron. Use a separate destination
# to distinguish scheduled output from the manual proof produced at setup.
sudo -u postgres install -d -m 0700 /var/lib/postgresql/bank_backups/cron-proof
CRON_TEST='* * * * * BACKUP_DIR=/var/lib/postgresql/bank_backups/cron-proof /var/lib/postgresql/my_backup.sh bank >> /var/lib/postgresql/bank_backups/cron-proof/cron.log 2>&1'
sudo -u postgres crontab -l > submission/crontab_postgres.txt
{ cat submission/crontab_postgres.txt; printf '%s\n' "$CRON_TEST"; } | sudo -u postgres crontab -
sudo -u postgres crontab -l > submission/crontab_during_test.txt
trap 'sudo -u postgres crontab - < submission/crontab_postgres.txt' EXIT
echo "Waiting for a new cron-created dump..."
CRON_BACKUP=''
for i in $(seq 1 36); do
  CRON_BACKUP="$(sudo sh -c 'test ! -f /var/lib/postgresql/bank_backups/cron-proof/cron.log || tail -n 1 /var/lib/postgresql/bank_backups/cron-proof/cron.log')"
  if [[ "$CRON_BACKUP" =~ ^/var/lib/postgresql/bank_backups/cron-proof/bank_[0-9]{8}_[0-9]{6}\.sql$ ]] && sudo test -s "$CRON_BACKUP"; then break; fi
  CRON_BACKUP=''
  sleep 5
done
[[ -n "$CRON_BACKUP" ]] || { echo 'No cron-produced backup'; sudo cat /var/lib/postgresql/bank_backups/cron-proof/cron.log || true; exit 1; }
sudo -u postgres crontab - < submission/crontab_postgres.txt
trap - EXIT
sudo cat "$CRON_BACKUP" > submission/bank_backup.sql
sudo cat /var/lib/postgresql/bank_backups/cron-proof/cron.log > submission/cron.log
{ date -u; sudo systemctl is-active cron; sudo stat "$CRON_BACKUP"; sha256sum submission/bank_backup.sql; } > submission/cron_evidence.txt
# Actual restore in disposable CI database. Keep original under another name.
sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d postgres -c 'ALTER DATABASE bank RENAME TO bank_source;'
sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d postgres < submission/bank_backup.sql > submission/restore.log 2>&1
sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d bank < 03_checks.sql > submission/restore_checks.txt 2>&1
sudo -u postgres psql -X -At -d bank -c "COPY (SELECT row_to_json(c)::text FROM customer c ORDER BY idcode) TO STDOUT" > submission/customer_after.txt
sudo -u postgres psql -X -At -d bank -c "COPY (SELECT row_to_json(a)::text FROM account a ORDER BY account_number) TO STDOUT" > submission/account_after.txt
diff -u submission/customer_before.txt submission/customer_after.txt
diff -u submission/account_before.txt submission/account_after.txt
sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d bank -c "SELECT conname, convalidated FROM pg_constraint WHERE contype='f' AND connamespace='public'::regnamespace ORDER BY conname;" >> submission/restore_checks.txt
printf '\nCustomer and account row comparison: PASS (identical after restore).\n' >> submission/restore_checks.txt
# Include actual evidence, not simulated output. Data row comparison files are unnecessary.
rm submission/customer_{before,after}.txt submission/account_{before,after}.txt
{
  echo '# PostgreSQL bank – kontrollaruanne'
  echo
  echo 'GitHub Actionsi ajutine Linuxi testkeskkond. Kõik kliendiandmed on sünteetilised.'
  echo 'Päris PostgreSQL, crontab ja pg_dump; varukoopia loodi croniga.'
  echo 'Ajastatud test käivitas sama varundusskripti kord minutis; pärast kontrolli jäi alles igapäevane ajastus kell 10.15.'
  echo 'Varukoopia taastati eraldi andmebaasi, kontrolliti 20 klienti, 20 kontot, kuut tabelit ja üht vaadet ning võrreldi alg- ja taastatud andmeid.'
  echo 'Ajutine CI-masin eemaldatakse jooksu lõpus; püsiva serveri igapäevane töö ei ole seega tõendatud.'
  echo
  printf 'CI jooks: %s/%s/actions/runs/%s\n' "$GITHUB_SERVER_URL" "$GITHUB_REPOSITORY" "$GITHUB_RUN_ID"
  printf 'Commit: %s\n' "$GITHUB_SHA"
  date -u
} > submission/README_KONTROLL_ET.md
cp 01_schema.sql 02_demo_data.sql 03_checks.sql my_backup.sh setup_and_backup.sh README_ET.md submission/
chmod 644 submission/*
echo 'All checks complete: actual cron backup and PostgreSQL restore PASS.'
cat submission/restore_checks.txt
