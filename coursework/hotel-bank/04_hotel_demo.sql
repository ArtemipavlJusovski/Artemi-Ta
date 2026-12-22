-- Test fixture: the booking fields have the same meaning and types as
-- the previously submitted hotel database. All rows are synthetic.
CREATE TABLE bookings (
 id BIGINT PRIMARY KEY AUTO_INCREMENT,
 room_id BIGINT NOT NULL,
 guest_id BIGINT NOT NULL,
 valid_from DATETIME NOT NULL,
 valid_thru DATETIME NOT NULL,
 payment_state TINYINT NOT NULL DEFAULT 0 COMMENT '0 awaiting, 1 paid, 2 refund issued',
 payment_at TIMESTAMP NULL DEFAULT NULL,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
INSERT INTO bookings(id, room_id, guest_id, valid_from, valid_thru)
VALUES (101, 2, 1, '2026-01-01', '2026-01-03'),
       (102, 3, 2, '2026-01-02', '2026-01-04'),
       (103, 4, 2, '2026-01-05', '2026-01-06');
