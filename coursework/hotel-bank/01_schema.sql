-- PostgreSQL 14+; execute in database bank_demo
BEGIN;
CREATE TABLE IF NOT EXISTS accounts (
  account_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_name TEXT NOT NULL,
  balance NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (balance >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS bank_transactions (
  transaction_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  debit_account_id BIGINT NOT NULL REFERENCES accounts(account_id),
  credit_account_id BIGINT NOT NULL REFERENCES accounts(account_id),
  amount NUMERIC(14,2) NOT NULL CHECK (amount > 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (debit_account_id <> credit_account_id)
);
CREATE TABLE IF NOT EXISTS transaction_errors (
  error_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  debit_account_id BIGINT,
  credit_account_id BIGINT,
  amount NUMERIC(14,2),
  error_message TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS loans (
  loan_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  borrower_name TEXT NOT NULL,
  principal NUMERIC(14,2) NOT NULL CHECK (principal > 0),
  annual_interest_rate NUMERIC(7,4) NOT NULL CHECK (annual_interest_rate >= 0 AND annual_interest_rate <= 100),
  months INT NOT NULL CHECK (months BETWEEN 1 AND 600),
  start_date DATE NOT NULL
);
CREATE TABLE IF NOT EXISTS loan_schedule (
  loan_id BIGINT NOT NULL REFERENCES loans(loan_id) ON DELETE CASCADE,
  installment_no INT NOT NULL,
  due_date DATE NOT NULL,
  payment NUMERIC(14,2) NOT NULL,
  principal_part NUMERIC(14,2) NOT NULL,
  interest_part NUMERIC(14,2) NOT NULL,
  remaining_balance NUMERIC(14,2) NOT NULL,
  PRIMARY KEY (loan_id, installment_no)
);
-- A small finance-data table for transfer between two databases.
CREATE TABLE IF NOT EXISTS finance_records (
  record_id INT PRIMARY KEY,
  description TEXT NOT NULL,
  amount NUMERIC(14,2) NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
COMMIT;
