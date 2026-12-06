-- PROJECT: Airport Operations & Passenger Booking Database System
-- FILE: database/seed_data.sql
-- DESCRIPTION: Sample data. Large enough for every query in queries/ to return rows,
--              and consistent with every constraint in schema.sql.
--              (Names and passport numbers are fictional.)

BEGIN;

-- Clean up existing data (CASCADE follows the foreign keys)
TRUNCATE TABLE security_check, baggage_check, booking_flight, baggage, boarding_pass,
               booking, flights, airlines, airport, passengers CASCADE;

-- 1. Independent entities ------------------------------------------------------------

INSERT INTO passengers (passenger_id, first_name, last_name, date_of_birth, gender,
                        country_of_citizenship, country_of_residence, passport_number, created_at, updated_at) VALUES
(101, 'Elena',   'Petrova',     '1992-05-14', 'Female', 'Kazakhstan',     'Kazakhstan',     'N1234567', '2026-01-10 08:00', '2026-01-10 08:00'),
(102, 'Arman',   'Saparov',     '1988-11-23', 'Male',   'Kazakhstan',     'Kazakhstan',     'N7654321', '2026-01-11 09:30', '2026-01-11 09:30'),
(103, 'John',    'Smith',       '1975-03-02', 'Male',   'United Kingdom', 'United Kingdom', 'UK998877', '2026-01-12 14:15', '2026-01-12 14:15'),
(104, 'Klara',   'Novotna',     '1995-08-19', 'Female', 'Czech Republic', 'Czech Republic', 'CZ554433', '2026-01-13 10:45', '2026-01-13 10:45'),
(105, 'Dana',    'Akhmetova',   '1999-02-07', 'Female', 'Kazakhstan',     'Kazakhstan',     'N2468135', '2026-02-01 12:00', '2026-02-01 12:00'),
(106, 'Timur',   'Bekov',       '1990-12-30', 'Male',   'Kazakhstan',     'Czech Republic', 'N1357924', '2026-02-03 16:20', '2026-02-03 16:20'),
(107, 'Petr',    'Dvorak',      '1983-07-11', 'Male',   'Czech Republic', 'Czech Republic', 'CZ112233', '2026-02-05 09:10', '2026-02-05 09:10'),
(108, 'Aigerim', 'Nurlanovna',  '1986-04-25', 'Female', 'Kazakhstan',     'Kazakhstan',     'N9081726', '2026-02-07 11:45', '2026-02-07 11:45'),
(109, 'Fiona',   'MacLeod',     '2001-09-03', 'Female', 'United Kingdom', 'United Kingdom', 'UK445566', '2026-02-09 13:30', '2026-02-09 13:30'),
(110, 'Ruslan',  'Omarov',      '1979-01-18', 'Male',   'Kazakhstan',     'Kazakhstan',     'N5647382', '2026-02-11 10:05', '2026-02-11 10:05');

INSERT INTO airport (airport_id, iata_code, airport_name, country, state, city, created_at, updated_at) VALUES
(1, 'PED', 'Pardubice Airport',                          'Czech Republic', 'Pardubice Region', 'Pardubice', '2026-01-01', '2026-01-01'),
(2, 'PIK', 'Glasgow Prestwick Airport',                  'United Kingdom', 'Scotland',         'Glasgow',   '2026-01-01', '2026-01-01'),
(3, 'NQZ', 'Nursultan Nazarbayev International Airport', 'Kazakhstan',     'Astana',           'Astana',    '2026-01-01', '2026-01-01'),
(4, 'ALA', 'Almaty International Airport',               'Kazakhstan',     'Almaty',           'Almaty',    '2026-01-01', '2026-01-01'),
(5, 'PRG', 'Vaclav Havel Airport Prague',                'Czech Republic', 'Prague',           'Prague',    '2026-01-01', '2026-01-01'); -- no flights yet

INSERT INTO airlines (airline_id, airline_code, airline_name, airline_country, created_at, updated_at) VALUES
(1, 'ANYN', 'Anyn Airways', 'Kazakhstan',     '2026-01-01', '2026-01-01'),
(2, 'NULI', 'Nuli Air',     'Czech Republic', '2026-01-01', '2026-01-01'),
(3, 'STPA', 'Steppe Air',   'Kazakhstan',     '2026-01-01', '2026-01-01'); -- no flights yet

-- 2. Flights ----------------------------------------------------------------------------
-- Status matches the times: Arrived = both actual times known, Scheduled = none yet.
INSERT INTO flights (flight_id, flight_no, airline_id, departure_airport_id, arrival_airport_id,
                     scheduled_departure, scheduled_arrival, actual_departure, actual_arrival,
                     departing_gate, arriving_gate, status, created_at, updated_at) VALUES
(501, 'AN-101', 1, 3, 1, '2026-06-15 06:00', '2026-06-15 11:30', '2026-06-15 06:02', '2026-06-15 11:28', 'A1', 'B3', 'Arrived',   '2026-02-01 12:00', '2026-06-15 11:28'),
(504, 'AN-103', 1, 3, 1, '2026-06-15 08:30', '2026-06-15 14:00', '2026-06-15 08:41', '2026-06-15 14:05', 'A1', 'B4', 'Arrived',   '2026-02-01 12:00', '2026-06-15 14:05'),
(502, 'NU-302', 2, 1, 2, '2026-06-16 14:00', '2026-06-16 16:45', '2026-06-16 13:58', '2026-06-16 16:50', 'C2', 'A5', 'Arrived',   '2026-02-02 13:00', '2026-06-16 16:50'),
(503, 'AN-205', 1, 2, 3, '2026-06-17 22:15', '2026-06-18 04:30', '2026-06-17 22:45', '2026-06-18 05:01', 'B1', 'A3', 'Arrived',   '2026-02-03 14:00', '2026-06-18 05:01'),
(505, 'AN-107', 1, 3, 4, '2026-06-20 09:00', '2026-06-20 10:40', '2026-06-20 09:05', '2026-06-20 10:38', 'A2', 'D1', 'Arrived',   '2026-02-04 10:00', '2026-06-20 10:38'),
(506, 'AN-101', 1, 3, 1, '2026-12-20 06:00', '2026-12-20 11:30', NULL,               NULL,               'A1', 'B3', 'Scheduled', '2026-08-01 12:00', '2026-08-01 12:00'),
(507, 'NU-310', 2, 1, 3, '2026-12-22 15:00', '2026-12-22 23:20', NULL,               NULL,               'C1', 'A4', 'Scheduled', '2026-08-02 12:00', '2026-08-02 12:00');

-- 3. Bookings -----------------------------------------------------------------------------
-- A cancelled booking keeps its original price; revenue queries filter on status instead.
INSERT INTO booking (booking_id, passenger_id, booking_platform, status, price, created_at, updated_at) VALUES
(1001, 101, 'Mobile App',    'Confirmed', 350.00, '2026-05-01 10:15', '2026-05-01 10:15'),
(1002, 102, 'Website',       'Confirmed', 420.50, '2026-05-02 11:30', '2026-05-02 11:30'),
(1003, 103, 'Agency Portal', 'Confirmed', 510.00, '2026-05-03 15:45', '2026-05-03 15:45'),
(1004, 104, 'Website',       'Cancelled', 380.00, '2026-05-04 09:00', '2026-05-04 14:20'),
(1005, 105, 'Website',       'Confirmed', 395.00, '2026-05-06 18:40', '2026-05-06 18:40'),
(1006, 106, 'Mobile App',    'Confirmed', 340.00, '2026-05-07 08:05', '2026-05-07 08:05'),
(1007, 107, 'Website',       'Confirmed', 450.00, '2026-05-09 21:10', '2026-05-09 21:10'),
(1008, 108, 'Agency Portal', 'Confirmed', 620.00, '2026-09-01 10:00', '2026-09-01 10:00'),
(1009, 109, 'Website',       'Confirmed', 410.00, '2026-05-20 12:30', '2026-05-20 12:30'),
(1010, 110, 'Mobile App',    'Confirmed', 365.00, '2026-09-03 19:45', '2026-09-03 19:45'),
(1011, 101, 'Website',       'Confirmed', 280.00, '2026-10-10 09:15', '2026-10-10 09:15'),
(1012, 103, 'Website',       'Confirmed', 520.00, '2026-05-25 17:00', '2026-05-25 17:00'); -- connecting PED->PIK->NQZ

INSERT INTO booking_flight (booking_flight_id, booking_id, flight_id, created_at, updated_at) VALUES
(4001, 1001, 501, '2026-05-01 10:15', '2026-05-01 10:15'),
(4002, 1002, 501, '2026-05-02 11:30', '2026-05-02 11:30'),
(4003, 1003, 502, '2026-05-03 15:45', '2026-05-03 15:45'),
(4004, 1004, 503, '2026-05-04 09:00', '2026-05-04 09:00'),
(4005, 1005, 504, '2026-05-06 18:40', '2026-05-06 18:40'),
(4006, 1006, 504, '2026-05-07 08:05', '2026-05-07 08:05'),
(4007, 1007, 501, '2026-05-09 21:10', '2026-05-09 21:10'),
(4008, 1008, 506, '2026-09-01 10:00', '2026-09-01 10:00'),
(4009, 1009, 505, '2026-05-20 12:30', '2026-05-20 12:30'),
(4010, 1010, 506, '2026-09-03 19:45', '2026-09-03 19:45'),
(4011, 1011, 507, '2026-10-10 09:15', '2026-10-10 09:15'),
(4012, 1012, 502, '2026-05-25 17:00', '2026-05-25 17:00'),
(4013, 1012, 503, '2026-05-25 17:00', '2026-05-25 17:00');

-- 4. Boarding passes and baggage (only for confirmed bookings on flights that operated) ---
INSERT INTO boarding_pass (boarding_pass_id, booking_id, flight_id, seat, created_at, updated_at) VALUES
(2001, 1001, 501, '12A', '2026-06-15 04:30', '2026-06-15 04:30'),
(2002, 1002, 501, '4C',  '2026-06-15 04:45', '2026-06-15 04:45'),
(2003, 1003, 502, '17D', '2026-06-16 12:15', '2026-06-16 12:15'),
(2005, 1005, 504, '8B',  '2026-06-15 06:50', '2026-06-15 06:50'),
(2006, 1006, 504, '8C',  '2026-06-15 07:05', '2026-06-15 07:05'),
(2007, 1007, 501, '21F', '2026-06-15 04:55', '2026-06-15 04:55'),
(2009, 1009, 505, '3A',  '2026-06-20 07:30', '2026-06-20 07:30'),
(2012, 1012, 502, '17E', '2026-06-16 12:20', '2026-06-16 12:20'),
(2013, 1012, 503, '9A',  '2026-06-16 12:20', '2026-06-16 12:20');

INSERT INTO baggage (baggage_id, booking_id, weight_in_kg, created_at, updated_at) VALUES
(3001, 1001, 21.50, '2026-06-15 04:35', '2026-06-15 04:35'),
(3002, 1001, 18.25, '2026-06-15 04:35', '2026-06-15 04:35'),
(3003, 1002, 29.00, '2026-06-15 04:50', '2026-06-15 04:50'),
(3005, 1005, 23.00, '2026-06-15 06:55', '2026-06-15 06:55'),
(3009, 1009, 15.50, '2026-06-20 07:35', '2026-06-20 07:35'),
(3012, 1012, 32.00, '2026-06-16 12:25', '2026-06-16 12:25');

-- 5. Check logs ----------------------------------------------------------------------------
INSERT INTO baggage_check (baggage_check_id, booking_id, passenger_id, check_result, created_at, updated_at) VALUES
(5001, 1001, 101, 'Passed',               '2026-06-15 04:40', '2026-06-15 04:40'),
(5002, 1002, 102, 'Passed',               '2026-06-15 04:55', '2026-06-15 04:55'),
(5003, 1012, 103, 'Cleared With Warning', '2026-06-16 12:30', '2026-06-16 12:30'), -- 32 kg bag
(5005, 1005, 105, 'Passed',               '2026-06-15 07:00', '2026-06-15 07:00'),
(5009, 1009, 109, 'Passed',               '2026-06-20 07:40', '2026-06-20 07:40');

INSERT INTO security_check (security_check_id, passenger_id, check_result, created_at, updated_at) VALUES
(6001, 101, 'Clear',                      '2026-06-15 05:00', '2026-06-15 05:00'),
(6002, 102, 'Clear',                      '2026-06-15 05:10', '2026-06-15 05:10'),
(6003, 103, 'Secondary Screening Passed', '2026-06-16 12:45', '2026-06-16 12:45'),
(6005, 105, 'Clear',                      '2026-06-15 07:15', '2026-06-15 07:15'),
(6006, 106, 'Clear',                      '2026-06-15 07:20', '2026-06-15 07:20'),
(6007, 107, 'Clear',                      '2026-06-15 05:05', '2026-06-15 05:05'),
(6009, 109, 'Clear',                      '2026-06-20 07:50', '2026-06-20 07:50');

COMMIT;
