-- Constraint tests: every statement below MUST be rejected by the database.
-- Run with: psql -v ON_ERROR_STOP=1 -d <db> -f tests/test_constraints.sql
-- Each case runs in a SAVEPOINT; if an invalid row is accepted, the test raises an error.

CREATE OR REPLACE FUNCTION expect_failure(test_name text, stmt text) RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE stmt;
    EXCEPTION WHEN integrity_constraint_violation OR check_violation OR not_null_violation
                   OR unique_violation OR foreign_key_violation THEN
        RAISE NOTICE 'PASS  %', test_name;
        RETURN;
    END;
    RAISE EXCEPTION 'FAIL  % — invalid data was accepted', test_name;
END;
$$ LANGUAGE plpgsql;

BEGIN;
SELECT expect_failure('negative price',
  $q$INSERT INTO booking VALUES (9001, 101, 'Website', 'Confirmed', -5)$q$);
SELECT expect_failure('unknown booking platform',
  $q$INSERT INTO booking VALUES (9002, 101, 'Fax', 'Confirmed', 100)$q$);
SELECT expect_failure('booking for missing passenger',
  $q$INSERT INTO booking VALUES (9003, 999, 'Website', 'Confirmed', 100)$q$);
SELECT expect_failure('flight arrives before it departs',
  $q$INSERT INTO flights (flight_id, flight_no, airline_id, departure_airport_id, arrival_airport_id,
       scheduled_departure, scheduled_arrival) VALUES (9004, 'X-1', 1, 3, 1, '2026-12-30 10:00', '2026-12-30 09:00')$q$);
SELECT expect_failure('flight to the same airport',
  $q$INSERT INTO flights (flight_id, flight_no, airline_id, departure_airport_id, arrival_airport_id,
       scheduled_departure, scheduled_arrival) VALUES (9005, 'X-2', 1, 3, 3, '2026-12-30 10:00', '2026-12-30 12:00')$q$);
SELECT expect_failure('status Arrived without actual times',
  $q$INSERT INTO flights (flight_id, flight_no, airline_id, departure_airport_id, arrival_airport_id,
       scheduled_departure, scheduled_arrival, status) VALUES (9006, 'X-3', 1, 3, 1, '2026-12-30 10:00', '2026-12-30 12:00', 'Arrived')$q$);
SELECT expect_failure('same seat twice on one flight',
  $q$INSERT INTO boarding_pass (boarding_pass_id, booking_id, flight_id, seat) VALUES (9007, 1007, 501, '12A')$q$);
SELECT expect_failure('invalid seat format',
  $q$INSERT INTO boarding_pass (boarding_pass_id, booking_id, flight_id, seat) VALUES (9008, 1011, 507, '000')$q$);
SELECT expect_failure('zero-weight bag',
  $q$INSERT INTO baggage (baggage_id, booking_id, weight_in_kg) VALUES (9009, 1001, 0)$q$);
SELECT expect_failure('baggage check for a passenger who does not own the booking',
  $q$INSERT INTO baggage_check (baggage_check_id, booking_id, passenger_id, check_result) VALUES (9010, 1001, 102, 'Passed')$q$);
SELECT expect_failure('duplicate passport',
  $q$INSERT INTO passengers (passenger_id, first_name, last_name, date_of_birth, country_of_citizenship, passport_number)
     VALUES (9011, 'A', 'B', '1990-01-01', 'Kazakhstan', 'N1234567')$q$);
SELECT expect_failure('same booking linked to the same flight twice',
  $q$INSERT INTO booking_flight (booking_flight_id, booking_id, flight_id) VALUES (9012, 1001, 501)$q$);
SELECT expect_failure('deleting an airport that has flights',
  $q$DELETE FROM airport WHERE airport_id = 3$q$);
SELECT expect_failure('missing passenger name',
  $q$INSERT INTO passengers (passenger_id, last_name, date_of_birth, country_of_citizenship, passport_number)
     VALUES (9013, 'B', '1990-01-01', 'Kazakhstan', 'N0000001')$q$);
ROLLBACK;

-- Behaviour tests ------------------------------------------------------------------
BEGIN;
-- updated_at trigger
UPDATE booking SET price = price WHERE booking_id = 1001;
DO $$ BEGIN
  IF (SELECT updated_at FROM booking WHERE booking_id = 1001) < now() - interval '1 minute' THEN
    RAISE EXCEPTION 'FAIL  updated_at trigger did not fire';
  END IF;
  RAISE NOTICE 'PASS  updated_at trigger';
END $$;
-- cascade: deleting a booking removes its boarding passes, baggage and links
DELETE FROM booking WHERE booking_id = 1001;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM boarding_pass WHERE booking_id = 1001)
     OR EXISTS (SELECT 1 FROM baggage WHERE booking_id = 1001)
     OR EXISTS (SELECT 1 FROM booking_flight WHERE booking_id = 1001) THEN
    RAISE EXCEPTION 'FAIL  ON DELETE CASCADE from booking';
  END IF;
  RAISE NOTICE 'PASS  ON DELETE CASCADE from booking';
END $$;
ROLLBACK;

DROP FUNCTION expect_failure(text, text);
