"""End-to-end integration checks: run after the fixture and pay_invoices main."""
from decimal import Decimal
from pay_invoices import bank_connection, hotel_connection, process_invoice, main

def check(condition, name):
    assert condition, name
    print("PASS:", name)

def snapshot():
    with bank_connection() as bank, hotel_connection() as hotel:
        with bank.cursor() as cur:
            cur.execute("SELECT account_id,balance FROM accounts ORDER BY account_id")
            balances = cur.fetchall()
            cur.execute("SELECT debit_account_id,credit_account_id,amount FROM bank_transactions ORDER BY transaction_id")
            tx = cur.fetchall()
            cur.execute("SELECT source_invoice_id,transaction_id FROM hotel_payment_receipts ORDER BY source_invoice_id")
            receipts = cur.fetchall()
            cur.execute("SELECT amount,error_message FROM transaction_errors ORDER BY error_id")
            errors = cur.fetchall()
            cur.execute("SELECT count(*),sum(principal_part),min(remaining_balance) FROM loan_schedule")
            schedule = cur.fetchone()
        with hotel.cursor() as cur:
            cur.execute("SELECT invoice_id,status,bank_transaction_id FROM hotel_invoices ORDER BY invoice_id")
            invoices = list(cur.fetchall())
            cur.execute("SELECT id,payment_state FROM bookings ORDER BY id")
            booking = list(cur.fetchall())
    return balances, tx, receipts, errors, schedule, invoices, booking

main()
first = snapshot()
balances, tx, receipts, errors, schedule, invoices, booking = first
check(balances == [(1,Decimal('1000.00')),(2,Decimal('250.00')),(3,Decimal('450.00'))],
      "correct debit and credit balances after two invoices")
check(tx == [(1,3,Decimal('200.00')),(2,3,Decimal('150.00'))], "two actual bank transaction rows")
check([r[0] for r in receipts] == [101,102], "two unique external invoice receipts")
check(len(errors)==1 and errors[0][0]==Decimal('900.00'), "insufficient funds logged; no third transfer")
check(schedule == (12,Decimal('12000.00'),Decimal('0.00')), "12 loan installments, principal repaid")
check([r[1] for r in invoices] == ['paid','paid','failed'] and
      [(r[0],r[2]) for r in invoices[:2]] == receipts and invoices[2][2] is None,
      "hotel invoice statuses and transaction references")
check(booking == [(101,1),(102,1),(103,0)], "hotel bookings marked paid only on success")
main()
check(snapshot()==first, "second normal run leaves state unchanged")

# Simulate a crash after the bank commit but before the hotel ACK by
# reverting ONLY the demo hotel acknowledgement (not touching the bank).
with hotel_connection() as hotel, bank_connection() as bank:
    with hotel.cursor() as cur:
        cur.execute("UPDATE hotel_invoices SET status='pending',bank_transaction_id=NULL,payment_at=NULL WHERE invoice_id=101")
        cur.execute("UPDATE bookings SET payment_state=0,payment_at=NULL WHERE id=101")
    hotel.commit()
    check(process_invoice(hotel,bank,101)=="OK", "existing bank receipt allows acknowledgement recovery")
check(snapshot()==first, "recovery does not debit twice")
print("ALL 10 CHECKS PASSED")
