-- Calculate an annuity payment schedule. Final installment corrects rounding.
CREATE OR REPLACE PROCEDURE generate_loan_schedule(p_loan_id BIGINT)
LANGUAGE plpgsql AS $$
DECLARE
  l loans%ROWTYPE;
  monthly_rate NUMERIC;
  regular_payment NUMERIC(14,2);
  balance_left NUMERIC(14,2);
  interest_due NUMERIC(14,2);
  principal_due NUMERIC(14,2);
  payment_due NUMERIC(14,2);
  n INT;
BEGIN
  SELECT * INTO l FROM loans WHERE loan_id = p_loan_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Laenu ID % ei leitud', p_loan_id; END IF;
  monthly_rate := l.annual_interest_rate / 1200;
  IF monthly_rate = 0 THEN
    regular_payment := ROUND(l.principal / l.months, 2);
  ELSE
    regular_payment := ROUND(l.principal * monthly_rate / (1 - POWER(1 + monthly_rate, -l.months)), 2);
  END IF;
  DELETE FROM loan_schedule WHERE loan_id = p_loan_id;
  balance_left := l.principal;
  FOR n IN 1..l.months LOOP
    interest_due := ROUND(balance_left * monthly_rate, 2);
    IF n = l.months THEN
      principal_due := balance_left;
      payment_due := principal_due + interest_due;
    ELSE
      payment_due := regular_payment;
      principal_due := LEAST(balance_left, GREATEST(0, payment_due - interest_due));
    END IF;
    balance_left := balance_left - principal_due;
    INSERT INTO loan_schedule(loan_id, installment_no, due_date, payment, principal_part, interest_part, remaining_balance)
    VALUES (p_loan_id, n, (l.start_date + (n || ' months')::INTERVAL)::DATE,
            payment_due, principal_due, interest_due, balance_left);
  END LOOP;
END; $$;

-- Log a failed transfer without changing account balances.
-- Return a status rather than raising an exception: a raised exception would roll back the log entry too.
CREATE OR REPLACE PROCEDURE transfer_money(
  p_debit BIGINT, p_credit BIGINT, p_amount NUMERIC,
  INOUT p_status TEXT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
  debit_balance NUMERIC(14,2);
  account_count INT;
BEGIN
  p_status := 'ERROR';
  IF p_amount IS NULL OR p_amount <= 0 OR p_amount > 999999999999.99 THEN
    INSERT INTO transaction_errors(debit_account_id, credit_account_id, amount, error_message)
    VALUES (p_debit, p_credit, p_amount, 'Summa peab olema positiivne ja lubatud vahemikus');
    RETURN;
  END IF;
  IF p_debit IS NULL OR p_credit IS NULL OR p_debit = p_credit THEN
    INSERT INTO transaction_errors(debit_account_id, credit_account_id, amount, error_message)
    VALUES (p_debit, p_credit, p_amount, 'Kontod peavad olema erinevad ja määratud');
    RETURN;
  END IF;
  -- Lock accounts in a stable order to reduce deadlock risk.
  PERFORM 1 FROM accounts WHERE account_id IN (p_debit, p_credit) ORDER BY account_id FOR UPDATE;
  SELECT COUNT(*) INTO account_count FROM accounts WHERE account_id IN (p_debit, p_credit);
  IF account_count <> 2 THEN
    INSERT INTO transaction_errors(debit_account_id, credit_account_id, amount, error_message)
    VALUES (p_debit, p_credit, p_amount, 'Üks või mõlemad kontod puuduvad');
    RETURN;
  END IF;
  SELECT balance INTO debit_balance FROM accounts WHERE account_id = p_debit;
  IF debit_balance < p_amount THEN
    INSERT INTO transaction_errors(debit_account_id, credit_account_id, amount, error_message)
    VALUES (p_debit, p_credit, p_amount, 'Kontol pole piisavalt raha');
    RETURN;
  END IF;
  UPDATE accounts SET balance = balance - p_amount WHERE account_id = p_debit;
  UPDATE accounts SET balance = balance + p_amount WHERE account_id = p_credit;
  INSERT INTO bank_transactions(debit_account_id, credit_account_id, amount)
  VALUES (p_debit, p_credit, p_amount);
  p_status := 'OK';
END; $$;
