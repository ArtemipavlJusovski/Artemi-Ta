-- Synthetic demonstration data. No real personal identity codes.
BEGIN;
INSERT INTO customertype (customer_type, description, discount) VALUES
('REG', 'Tavaklient', 0.00), ('VIP', 'VIP-klient', 5.00);
INSERT INTO accounttype (account_type, description, interest_rate, marginal) VALUES
('CUR', 'Arvelduskonto', 0.00, 0.00), ('SAV', 'Hoiukonto', 1.50, 0.00);
INSERT INTO customer (idcode, first_name, last_name, residency, customer_type, email, address) VALUES
(90000000001, 'Mari', 'Tamm', 'EST', 'REG', 'mari.tamm@example.com', 'Tallinn'),
(90000000002, 'Jaan', 'Kask', 'EST', 'REG', 'jaan.kask@example.com', 'Tartu'),
(90000000003, 'Anna', 'Saar', 'EST', 'VIP', 'anna.saar@example.com', 'Parnu'),
(90000000004, 'Karl', 'Mets', 'EST', 'REG', 'karl.mets@example.com', 'Narva'),
(90000000005, 'Liis', 'Oja', 'EST', 'REG', 'liis.oja@example.com', 'Tallinn'),
(90000000006, 'Peeter', 'Kivi', 'EST', 'VIP', 'peeter.kivi@example.com', 'Tartu'),
(90000000007, 'Eva', 'Lepp', 'EST', 'REG', 'eva.lepp@example.com', 'Viljandi'),
(90000000008, 'Mark', 'Pold', 'EST', 'REG', 'mark.pold@example.com', 'Rakvere'),
(90000000009, 'Kati', 'Kuusk', 'EST', 'REG', 'kati.kuusk@example.com', 'Tallinn'),
(90000000010, 'Rasmus', 'Karu', 'EST', 'VIP', 'rasmus.karu@example.com', 'Tartu'),
(90000000011, 'Laura', 'Rebane', 'EST', 'REG', 'laura.rebane@example.com', 'Parnu'),
(90000000012, 'Martin', 'Ilves', 'EST', 'REG', 'martin.ilves@example.com', 'Narva'),
(90000000013, 'Sandra', 'Magi', 'EST', 'REG', 'sandra.magi@example.com', 'Tallinn'),
(90000000014, 'Andres', 'Raud', 'EST', 'VIP', 'andres.raud@example.com', 'Haapsalu'),
(90000000015, 'Helena', 'Kukk', 'EST', 'REG', 'helena.kukk@example.com', 'Tartu'),
(90000000016, 'Oliver', 'Sepp', 'EST', 'REG', 'oliver.sepp@example.com', 'Tallinn'),
(90000000017, 'Grete', 'Roos', 'EST', 'REG', 'grete.roos@example.com', 'Rapla'),
(90000000018, 'Erik', 'Paju', 'EST', 'VIP', 'erik.paju@example.com', 'Paide'),
(90000000019, 'Kristi', 'Lill', 'EST', 'REG', 'kristi.lill@example.com', 'Tartu'),
(90000000020, 'Siim', 'Vaher', 'EST', 'REG', 'siim.vaher@example.com', 'Tallinn');
INSERT INTO account (account_number, customer_id, account_type, balance)
SELECT 100000000000 + row_number() OVER (ORDER BY idcode), idcode, 'CUR', 1000.00
FROM customer;
COMMIT;
