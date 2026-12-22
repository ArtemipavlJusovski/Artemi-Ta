-- Run in the HOTEL database (MariaDB), which already contains bookings.
-- The old bookings table has payment state and date but no amount.
CREATE TABLE IF NOT EXISTS hotel_invoices (
 invoice_id BIGINT PRIMARY KEY AUTO_INCREMENT,
 booking_id BIGINT NOT NULL UNIQUE,
 debit_account_id BIGINT NOT NULL COMMENT 'Mapped PostgreSQL demo bank account',
 credit_account_id BIGINT NOT NULL COMMENT 'Mapped PostgreSQL demo hotel account',
 amount DECIMAL(14,2) NOT NULL CHECK (amount > 0),
 status ENUM('pending','paid','failed') NOT NULL DEFAULT 'pending',
 bank_transaction_id BIGINT UNIQUE,
 payment_at TIMESTAMP NULL DEFAULT NULL,
 error_message VARCHAR(255),
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(booking_id) REFERENCES bookings(id),
 CHECK (debit_account_id <> credit_account_id)
) ENGINE=InnoDB;
