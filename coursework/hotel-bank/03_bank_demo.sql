-- Only synthetic test accounts. No real money or personal data.
INSERT INTO accounts(owner_name, balance) VALUES
 ('Demo guest A', 1200.00), ('Demo guest B', 400.00), ('Demo hotel', 100.00);
INSERT INTO loans(borrower_name, principal, annual_interest_rate, months, start_date)
VALUES ('Demo borrower', 12000.00, 6.0, 12, DATE '2026-01-01');
CALL generate_loan_schedule(1);
CREATE TABLE hotel_payment_receipts (
  source_invoice_id BIGINT PRIMARY KEY,
  debit_account_id BIGINT NOT NULL REFERENCES accounts(account_id),
  credit_account_id BIGINT NOT NULL REFERENCES accounts(account_id),
  amount NUMERIC(14,2) NOT NULL CHECK (amount > 0),
  transaction_id BIGINT UNIQUE NOT NULL REFERENCES bank_transactions(transaction_id),
  received_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
