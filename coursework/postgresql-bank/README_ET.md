# PostgreSQL – Bank (ülesanne nr 6)

**Õppija:** Artemi Pavljukovski
**Aine:** Andmebaasid II
**Õpetaja:** Üllar Lindmaa

## Ülesande nõuded ja teostus

| Nõue | Teostus |
|---|---|
| MySQL `bnk.sql` → PostgreSQL | `01_schema.sql`: kuus tabelit ja vaade `customer_accounts`, võtmed ja indeksid säilitatud |
| Andmebaas `bank` kaustas `/data/bank` | `setup_and_backup.sh` loob kausta, `tbl_bank` tablespace'i ja `bank` andmebaasi õiges tablespace'is |
| `customer` tabelisse 20 rida | `02_demo_data.sql`: 20 väljamõeldud inimest, 20 kontot ja vajalikud tüübikirjed |
| Backup cron abil | `my_backup.sh` ja postgres-kasutaja crontab: `15 10 * * *` |
| Saata lahtipakitud backup | Pärast skripti käivitamist tekib `submission/bank_backup.sql`, PostgreSQL `pg_dump` tavalise (plain) SQL-ina |

## Käivitamine Linuxis / Ubuntu / WSL-is

1. Paigalda PostgreSQL ja cron, nt Ubuntu peal `sudo apt update && sudo apt install -y postgresql postgresql-client cron`. PostgreSQL-i server ja cron-teenus peavad töötama (Linuxis `sudo systemctl enable --now postgresql cron`; WSL-is võivad teenused vajada eraldi käivitamist).
2. Paki ZIP lahti ja käivita kaustas:

```bash
bash setup_and_backup.sh
```

Skript küsib sudo-õigusi ning loob **päris PostgreSQL-i andmebaasi**, kontrollib skeemi ja 20 klienti, seadistab croni ning käivitab esimese varunduse kohe. Skript **ei kustuta** olemasolevat `bank` andmebaasi. Kui selline baas on juba loodud, kontrollib ta olemasolevaid andmeid ega kirjuta neid üle; mittevastavuse korral lõpetab veaga.

3. Kontrolli väljundit:

```bash
ls -lh submission/
head -30 submission/bank_backup.sql
cat submission/crontab_postgres.txt
cat submission/kontroll.txt
```

`bank_backup.sql` on **lahtipakitud**, otse PostgreSQL-ist loodud SQL-tekst, mitte ZIP ega käsitsi fabritseeritud backup. Varukoopial on CREATE DATABASE andmed. Kui tablespace `tbl_bank` taastamise masinas puudub, peab selle eelnevalt looma vastavas asukohas.

## Ülesande kontroll

```bash
sudo -u postgres psql -d bank -f 03_checks.sql
sudo -u postgres crontab -l
```

Kontroll näitab `bank`, tablespace `tbl_bank`, asukohta `/data/bank`, kuut tabelit, üht vaadet ning täpselt 20 klienti ja 20 kontot. Korrapärane `cron`-käivitus ise leiab aset alles järgmise ajastatud töö ajal; üks kohene käsitsi käivitus tõendab, et varundusskript töötab. Ajastatud käivituse tõendamiseks lisa hiljem `cron.log` või ekraanipilt.

## Olulised märkused

- Algne õpetaja fail on säilitatud kui `bnk_original_mysql.sql`. See on **ainult skeem** (ei sisalda `INSERT`-ridu). Seetõttu on kõik näidisandmed **sünteetilised**. Isikukoodilaadsed numbrid ei ole päris inimeste andmed, `example.com` aadressid on testandmed.
- MySQL `bigint unsigned` asemel kasutatakse PostgreSQL `bigint` koos mitte-negatiivsete väärtuste kontrolliga. MySQL `AUTO_INCREMENT` asendati PostgreSQL identity veergudega. Reserveeritud sõna `transaction` on topeltjutumärkides.
- Õpetaja juhendi `mkdir /bank` käsk läheb vastuollu eesmärgiga `/data/bank`; kasutasin õigesti `/data/bank`.
- `my_backup.sh` on ühilduv asendusskript (õpetaja **originaalset** `my_backup.sh` faili selles paketis ei olnud). Koostasime samaväärse lahenduse vastavalt juhendile.
- Fail `bnk_original_mysql.sql` ning `01_schema.sql` ja `02_demo_data.sql` ei ole tõend sellest, et cron ja pg_dump on masinas käivitatud. Selle tõendi annab ainult `submission/bank_backup.sql` pärast skripti käivitamist.

## Vajadusel taastatav SQL ka ilma PostgreSQL-i serverita

Fail `bank_restoreable_schema_data.sql` ühendab skeemi ja 20 testkliendi andmed üheks loetavaks SQL-skriptiks. See on valmis importimiseks, kuid **ei ole** käivitatud PostgreSQL-i `pg_dump` ega tõenda crontab'i tegelikku käivitamist. Õpetaja nõutud ehtsa varukoopia jaoks käivita ikkagi `setup_and_backup.sh` ja esita fail `submission/bank_backup.sql`.

## Esitamine

Teamsi ülesanne: https://assignments.edu.cloud.microsoft/classes/70c4cfe8-ca82-4f68-94db-41052c220b13/assignments/5e4d99e5-fe19-4c0a-9063-35cf97c527cd

**Õpetaja küsib just lahtipakitud varukoopiat.** Saada pärast käivitamist `submission/bank_backup.sql`; lisaks võib saata `submission/crontab_postgres.txt`, `submission/kontroll.txt`, `README_ET.md` ja skriptid. Ära esita ettevalmistatud ZIP-i ainsa varukoopiatõendina.
