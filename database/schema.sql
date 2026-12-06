-- PROJECT: Airport Operations & Passenger Booking Database System
-- FILE: database/schema.sql
-- DESCRIPTION: Schema definition (PostgreSQL 13+)
--
-- Design notes
--  * Every column that the business cannot do without is NOT NULL.
--  * Domain rules live in CHECK constraints (prices >= 0, arrival after departure, ...),
--    so invalid data is rejected by the database itself, not only by the application.
--  * Foreign keys declare what happens on delete: dependent records (boarding passes,
--    baggage, check logs) are removed with their booking; master data (airports,
--    airlines, passengers with bookings) cannot be deleted while it is referenced.
--  * Every foreign key column is indexed (PostgreSQL does not do this automatically).
--  * updated_at is maintained by a trigger, so it changes on every UPDATE.

-- Drop existing objects (most dependent first)
DROP TABLE IF EXISTS security_check, baggage_check, booking_flight, baggage,
                     boarding_pass, booking, flights, airlines, airport, passengers CASCADE;
DROP FUNCTION IF EXISTS set_updated_at() CASCADE;

-- Core tables -------------------------------------------------------------------

CREATE TABLE passengers (
    passenger_id           INT          PRIMARY KEY,
    first_name             VARCHAR(50)  NOT NULL,
    last_name              VARCHAR(50)  NOT NULL,
    date_of_birth          DATE         NOT NULL CHECK (date_of_birth > DATE '1900-01-01'),
    gender                 VARCHAR(20),
    country_of_citizenship VARCHAR(60)  NOT NULL,
    country_of_residence   VARCHAR(60),
    passport_number        VARCHAR(20)  NOT NULL,
    created_at             TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at             TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    -- a passport number is unique within the issuing country
    CONSTRAINT uq_passenger_passport UNIQUE (country_of_citizenship, passport_number)
);

CREATE TABLE airport (
    airport_id   INT          PRIMARY KEY,
    iata_code    CHAR(3)      UNIQUE CHECK (iata_code ~ '^[A-Z]{3}$'),
    airport_name VARCHAR(100) NOT NULL,
    country      VARCHAR(60)  NOT NULL,
    state        VARCHAR(60),
    city         VARCHAR(60)  NOT NULL,
    created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE airlines (
    airline_id      INT          PRIMARY KEY,
    airline_code    VARCHAR(4)   NOT NULL UNIQUE,
    airline_name    VARCHAR(100) NOT NULL,
    airline_country VARCHAR(60)  NOT NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Operational tables ------------------------------------------------------------

CREATE TABLE flights (
    flight_id            INT         PRIMARY KEY,
    flight_no            VARCHAR(10) NOT NULL,
    airline_id           INT         NOT NULL REFERENCES airlines (airline_id) ON DELETE RESTRICT,
    departure_airport_id INT         NOT NULL REFERENCES airport (airport_id) ON DELETE RESTRICT,
    arrival_airport_id   INT         NOT NULL REFERENCES airport (airport_id) ON DELETE RESTRICT,
    scheduled_departure  TIMESTAMP   NOT NULL,
    scheduled_arrival    TIMESTAMP   NOT NULL,
    actual_departure     TIMESTAMP,
    actual_arrival       TIMESTAMP,
    departing_gate       VARCHAR(10),
    arriving_gate        VARCHAR(10),
    status               VARCHAR(20) NOT NULL DEFAULT 'Scheduled'
        CHECK (status IN ('Scheduled', 'Delayed', 'Departed', 'Arrived', 'Cancelled')),
    created_at           TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at           TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_flight_route     CHECK (departure_airport_id <> arrival_airport_id),
    CONSTRAINT ck_flight_schedule  CHECK (scheduled_arrival > scheduled_departure),
    CONSTRAINT ck_flight_actual    CHECK (actual_arrival IS NULL OR actual_departure IS NULL
                                          OR actual_arrival > actual_departure),
    -- an arrived flight must have actual times; a scheduled one must not
    CONSTRAINT ck_flight_status_times CHECK (
        (status = 'Arrived'   AND actual_departure IS NOT NULL AND actual_arrival IS NOT NULL) OR
        (status = 'Departed'  AND actual_departure IS NOT NULL AND actual_arrival IS NULL) OR
        (status IN ('Scheduled', 'Delayed', 'Cancelled') AND actual_departure IS NULL
                                                         AND actual_arrival IS NULL)),
    -- the same flight number cannot be operated twice at the same time
    CONSTRAINT uq_flight_no_departure UNIQUE (flight_no, scheduled_departure)
);

CREATE TABLE booking (
    booking_id       INT          PRIMARY KEY,
    passenger_id     INT          NOT NULL REFERENCES passengers (passenger_id) ON DELETE RESTRICT,
    booking_platform VARCHAR(30)  NOT NULL
        CHECK (booking_platform IN ('Website', 'Mobile App', 'Agency Portal', 'Airport Counter')),
    status           VARCHAR(20)  NOT NULL DEFAULT 'Confirmed'
        CHECK (status IN ('Pending', 'Confirmed', 'Cancelled', 'Refunded')),
    price            NUMERIC(8,2) NOT NULL CHECK (price >= 0),
    created_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    -- lets child tables reference (booking_id, passenger_id) together, see baggage_check
    CONSTRAINT uq_booking_passenger UNIQUE (booking_id, passenger_id)
);

CREATE TABLE boarding_pass (
    boarding_pass_id INT        PRIMARY KEY,
    booking_id       INT        NOT NULL REFERENCES booking (booking_id) ON DELETE CASCADE,
    flight_id        INT        NOT NULL REFERENCES flights (flight_id) ON DELETE CASCADE,
    seat             VARCHAR(4) NOT NULL CHECK (seat ~ '^[0-9]{1,2}[A-K]$'),
    created_at       TIMESTAMP  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at       TIMESTAMP  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_boarding_seat    UNIQUE (flight_id, seat),       -- no double-booked seats
    CONSTRAINT uq_boarding_booking UNIQUE (booking_id, flight_id)  -- one pass per booking per flight
);

CREATE TABLE baggage (
    baggage_id   INT          PRIMARY KEY,
    booking_id   INT          NOT NULL REFERENCES booking (booking_id) ON DELETE CASCADE,
    weight_in_kg NUMERIC(5,2) NOT NULL CHECK (weight_in_kg > 0 AND weight_in_kg <= 100),
    created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Relationship and tracking tables ------------------------------------------------

-- Booking <-> Flight (many-to-many: one booking can contain connecting flights)
CREATE TABLE booking_flight (
    booking_flight_id INT       PRIMARY KEY,
    booking_id        INT       NOT NULL REFERENCES booking (booking_id) ON DELETE CASCADE,
    flight_id         INT       NOT NULL REFERENCES flights (flight_id) ON DELETE RESTRICT,
    created_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_booking_flight UNIQUE (booking_id, flight_id)
);

CREATE TABLE baggage_check (
    baggage_check_id INT         PRIMARY KEY,
    booking_id       INT         NOT NULL,
    passenger_id     INT         NOT NULL,
    check_result     VARCHAR(30) NOT NULL
        CHECK (check_result IN ('Passed', 'Cleared With Warning', 'Rejected')),
    created_at       TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at       TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    -- composite FK: the passenger must be the one who owns the booking
    CONSTRAINT fk_baggage_check_booking FOREIGN KEY (booking_id, passenger_id)
        REFERENCES booking (booking_id, passenger_id) ON DELETE CASCADE
);

CREATE TABLE security_check (
    security_check_id INT         PRIMARY KEY,
    passenger_id      INT         NOT NULL REFERENCES passengers (passenger_id) ON DELETE CASCADE,
    check_result      VARCHAR(30) NOT NULL
        CHECK (check_result IN ('Clear', 'Secondary Screening Passed', 'Denied', 'No Show')),
    created_at        TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes on foreign keys and common filters ----------------------------------------
CREATE INDEX ix_flights_airline        ON flights (airline_id);
CREATE INDEX ix_flights_dep_airport    ON flights (departure_airport_id, scheduled_departure);
CREATE INDEX ix_flights_arr_airport    ON flights (arrival_airport_id);
CREATE INDEX ix_booking_passenger      ON booking (passenger_id);
CREATE INDEX ix_boarding_pass_booking  ON boarding_pass (booking_id);
CREATE INDEX ix_baggage_booking        ON baggage (booking_id);
CREATE INDEX ix_booking_flight_flight  ON booking_flight (flight_id);
CREATE INDEX ix_baggage_check_booking  ON baggage_check (booking_id, passenger_id);
CREATE INDEX ix_security_passenger     ON security_check (passenger_id);

-- updated_at maintenance ----------------------------------------------------------
CREATE FUNCTION set_updated_at() RETURNS trigger AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['passengers', 'airport', 'airlines', 'flights', 'booking',
                             'boarding_pass', 'baggage', 'booking_flight', 'baggage_check',
                             'security_check']
    LOOP
        EXECUTE format('CREATE TRIGGER trg_%1$s_updated_at BEFORE UPDATE ON %1$I
                        FOR EACH ROW EXECUTE FUNCTION set_updated_at()', t);
    END LOOP;
END $$;
