"""Pay pending invoices from demo MariaDB hotel through PostgreSQL bank.

The PostgreSQL receipt and bank transfer commit atomically.
The hotel acknowledgement happens after that commit. If acknowledgement
fails, a repeat uses the same receipt, avoiding duplicate debits.
This is a teaching example (not a live payment system).
"""
import os
from decimal import Decimal
import pymysql
import psycopg

def hotel_connection():
    return pymysql.connect(
        host=os.environ.get("HOTEL_HOST", "127.0.0.1"),
        port=int(os.environ.get("HOTEL_PORT", "3306")),
        user=os.environ["HOTEL_USER"],
        password=os.environ["HOTEL_PASSWORD"],
        database=os.environ.get("HOTEL_DB", "hotel_demo"),
        autocommit=False,
    )

def bank_connection():
    return psycopg.connect(os.environ["BANK_DSN"])

def process_invoice(hotel, bank, invoice_id):
    try:
        # Row lock prevents simultaneous processing in the hotel.
        with hotel.cursor() as h:
            h.execute("""SELECT booking_id,debit_account_id,credit_account_id,amount,status
                         FROM hotel_invoices WHERE invoice_id=%s FOR UPDATE""", (invoice_id,))
            row = h.fetchone()
            if row is None or row[4] != "pending":
                hotel.commit()
                return "SKIPPED"
            booking_id, debit, credit, amount, _ = row
            if amount <= 0 or amount != amount.quantize(Decimal("0.01")):
                raise ValueError("Invalid invoice amount")
            with bank.cursor() as b:
                # A DB-side transaction lock and unique receipt handle duplicate requests.
                b.execute("SELECT pg_advisory_xact_lock(%s::bigint)", (invoice_id,))
                b.execute("""SELECT debit_account_id,credit_account_id,amount,transaction_id
                             FROM hotel_payment_receipts WHERE source_invoice_id=%s""",
                          (invoice_id,))
                seen = b.fetchone()
                if seen:
                    if tuple(seen[:3]) != (debit, credit, amount):
                        raise ValueError("Invoice differs from committed receipt")
                    transaction_id = seen[3]
                    status = "OK"
                else:
                    b.execute("CALL transfer_money(%s,%s,%s,NULL)", (debit, credit, amount))
                    status = b.fetchone()[0]
                    transaction_id = None
                    if status == "OK":
                        b.execute("SELECT currval(pg_get_serial_sequence('bank_transactions','transaction_id'))")
                        transaction_id = b.fetchone()[0]
                        b.execute("""INSERT INTO hotel_payment_receipts
                            (source_invoice_id,debit_account_id,credit_account_id,amount,transaction_id)
                            VALUES (%s,%s,%s,%s,%s)""", (invoice_id,debit,credit,amount,transaction_id))
                # Both the bank transaction and receipt (or rejected payment log) are durable.
                bank.commit()
            if status == "OK":
                h.execute("""UPDATE hotel_invoices SET status='paid',bank_transaction_id=%s,
                             payment_at=CURRENT_TIMESTAMP,error_message=NULL WHERE invoice_id=%s""",
                          (transaction_id,invoice_id))
                h.execute("UPDATE bookings SET payment_state=1,payment_at=CURRENT_TIMESTAMP WHERE id=%s",
                          (booking_id,))
            else:
                h.execute("""UPDATE hotel_invoices SET status='failed',
                             error_message='Bank rejected payment; see transaction_errors'
                             WHERE invoice_id=%s""", (invoice_id,))
            hotel.commit()
            return status
    except Exception:
        bank.rollback()
        hotel.rollback()
        raise

def main():
    with hotel_connection() as hotel, bank_connection() as bank:
        with hotel.cursor() as h:
            h.execute("SELECT invoice_id FROM hotel_invoices WHERE status='pending' ORDER BY invoice_id")
            ids = [row[0] for row in h.fetchall()]
        hotel.commit()
        for invoice_id in ids:
            print(f"Invoice {invoice_id}: {process_invoice(hotel, bank, invoice_id)}")
        print(f"Processed {len(ids)} pending invoice(s).")

if __name__ == "__main__":
    main()
