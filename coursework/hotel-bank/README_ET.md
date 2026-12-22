# Andmebaasid II — hotelli ja panga andmebaaside ühendamine

Täiendus Teamsi ülesandele „2026-04-08 Postgresql + presentatsioon” (22.04.2026 täpsustus).

## Eesmärk

Varasem projekt oli MariaDB/MySQL hotelli andmebaas. Selle tabelis `bookings`
olid väljad `payment_state` (0 ootel, 1 tasutud, 2 tagastus) ja `payment_at`,
kuid arve summat ei olnud. Uus tabel `hotel_invoices` seob broneeringu
arve, summa, konto kaardistuse ning makse oleku. See on päris ühendus kahe
eraldi andmebaasi vahel: Python loeb tasumata hotelli arved, kutsub teises
andmebaasis panga `transfer_money` protseduuri ja uuendab hotelli makse olekut.

Kõik näidisandmed on sünteetilised. Algset hotelli andmebaasi eksporti,
isikuandmeid ja muid andmeid ei ole repositooriumisse kopeeritud.
See ei ole päris raha ega ühendus päris pangaga.

## Paigaldamine ja käivitamine

1. Loo kaks tühja eraldi andmebaasi: PostgreSQL `bank_demo` ja MariaDB
   `hotel_demo`. Testiks on automaatne GitHub Actions töövoog, mis loob need
   andmebaasid konteinerites.
2. PostgreSQL-is käivita `01_schema.sql`, `02_procedures.sql`, `03_bank_demo.sql`.
   Need sisaldavad laenude ja laenugraafiku, kontode, tehingute, vigade ja
   hotelli arve välise kviitungi tabelit.
3. MariaDB testandmebaasis käivita `04_hotel_demo.sql`,
   `05_hotel_invoice_migration.sql`, `06_hotel_invoices_demo.sql`.
   Kui kasutad varasemat hotelli baasi, käivita selle koopias üksnes
   migratsioon 05 ning sisesta sobivad fiktiivsed arved ja kontokaardistus.
   04 on testiks vajalik selle broneeringutabeli lihtsustatud vaste, mitte kogu hotelli dump.
4. `pip install -r requirements.txt`
5. Määra keskkonnamuutujad BANK_DSN, HOTEL_HOST (vaikimisi localhost),
   HOTEL_PORT (3306), HOTEL_USER, HOTEL_PASSWORD, HOTEL_DB (hotel_demo).
   Kasuta eraldi õppeandmebaase ja oma testkasutajaid.
6. Värskes näidisbaasis käivita `python verify.py`. Skript töötleb
   arved, kontrollib tulemused ja testib korduskäivitust. Tavakasutuseks
   on `python pay_invoices.py`.

## Kontrollstsenaariumid

- Algjäägid: 1200, 400, 100 EUR; arved 200 ja 150 EUR -> jäägid 1000, 250, 450.
- Kolmas arve 900 EUR lükatakse tagasi: makset ei tehta, viga salvestatakse
  transaction_errors tabelisse ning hotelli arve märgitakse failed.
- Õnnestunud arvetel on panga tehingunumber ja broneering payment_state=1.
- Laenu 12000 EUR, 6%, 12 kuud: 12 graafikurida ja lõppjääk 0.
- Korduskäivitamisel ei teki topeltmakseid. Pangas on arve ID alusel
  kordumatu kviitung samas tehingus kui konto debiteerimine/krediteerimine.
- Kui pank on makse kinnitanud, kuid hotellipoolne kinnitus katkeb,
  tuvastab uus päring olemasoleva kviitungi ja taastab hotelli oleku.

## Piirangud

Koolitöö on lihtsustatud: eraldi andmebaaside vahel ei ole globaalselt
atomaarset hajutatud transaktsiooni. Kviitung ja idempotentsus võimaldavad
katkestusest taastuda. Arveid ei muudeta pärast makse algust; ainult üks
hotelli lähteandmebaas (välised ID-d on selles unikaalsed).
Päris süsteem vajab täiendavaid õigusi, autentimist, auditeerimist,
valuutakontrolli, käsitsi vea lahendamist ja turvanõudeid.
Varasem MariaDB esitlus on juba esitatud Teamsis; õpetaja juhendi järgi
on nõutav ka suuline seletus ja vestlus. See täiendus ei asenda vestlust.
