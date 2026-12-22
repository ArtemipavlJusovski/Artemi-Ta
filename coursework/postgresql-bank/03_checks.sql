-- Check objects, referential integrity, customer count and tablespace.
-- Run using: sudo -u postgres psql -X -v ON_ERROR_STOP=1 -d bank -f 03_checks.sql
SELECT current_database() AS database_name,
       t.spcname AS database_tablespace,
       pg_tablespace_location(t.oid) AS tablespace_path
FROM pg_database AS d
JOIN pg_tablespace AS t ON t.oid = d.dattablespace
WHERE d.datname = current_database();

SELECT COUNT(*) AS customers FROM public.customer;
SELECT COUNT(*) AS accounts FROM public.account;
SELECT COUNT(*) AS customer_accounts_rows FROM public.customer_accounts;
SELECT COUNT(*) AS customertypes FROM public.customertype;
SELECT COUNT(*) AS accounttypes FROM public.accounttype;
SELECT COUNT(*) AS transactions FROM public."transaction";
SELECT COUNT(*) AS base_tables
FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
SELECT COUNT(*) AS views
FROM information_schema.views
WHERE table_schema = 'public' AND table_name='customer_accounts';

DO $$
DECLARE
  table_count integer;
  view_count integer;
  tablespace_name text;
  tablespace_path text;
BEGIN
  IF current_database() <> 'bank' THEN
    RAISE EXCEPTION 'Expected database bank; found %', current_database();
  END IF;
  SELECT t.spcname, pg_tablespace_location(t.oid)
  INTO tablespace_name, tablespace_path
  FROM pg_database AS d
  JOIN pg_tablespace AS t ON t.oid = d.dattablespace
  WHERE d.datname = current_database();
  IF tablespace_name <> 'tbl_bank' OR tablespace_path <> '/data/bank' THEN
    RAISE EXCEPTION 'Expected tbl_bank at /data/bank; found % at %', tablespace_name, tablespace_path;
  END IF;
  IF (SELECT count(*) FROM public.customer) <> 20 THEN
    RAISE EXCEPTION 'Customer count must equal 20';
  END IF;
  IF (SELECT count(*) FROM public.account) <> 20 THEN
    RAISE EXCEPTION 'Account count must equal 20';
  END IF;
  IF (SELECT count(*) FROM public.customer_accounts) <> 20 THEN
    RAISE EXCEPTION 'Expected 20 rows in customer_accounts view';
  END IF;
  SELECT count(*) INTO table_count FROM information_schema.tables
    WHERE table_schema='public' AND table_type='BASE TABLE';
  SELECT count(*) INTO view_count FROM information_schema.views
    WHERE table_schema='public' AND table_name='customer_accounts';
  IF table_count <> 6 OR view_count <> 1 THEN
    RAISE EXCEPTION 'Expected 6 tables and 1 view; got % and %', table_count, view_count;
  END IF;
  RAISE NOTICE 'OK: bank, tbl_bank, /data/bank, 20 customers, 20 accounts, 6 tables, 1 view';
END $$;
