-- PROJECT: Airport Operations & Passenger Booking Database System
-- FILE: queries/01_relational_joins.sql
-- DESCRIPTION: Core relational join scripts demonstrating data integrity


-- QUERY 1: Inner Join - Flights and Departure Airport Mapping
-- OBJECTIVE: Extract flight IDs along with their valid departure country for a specific date range.
-- NOTE: half-open interval [Jun 1, Jul 1). `BETWEEN '...-01' AND '...-30'` would silently
--       drop every flight after 00:00 on the last day, because the column is a TIMESTAMP.
SELECT
    f.flight_id,
    a.country,
    f.scheduled_departure
FROM flights f
INNER JOIN airport a ON f.departure_airport_id = a.airport_id
WHERE f.scheduled_departure >= DATE '2026-06-01'
  AND f.scheduled_departure <  DATE '2026-07-01'
ORDER BY f.scheduled_departure;

-- MECHANICS: Only flights with a valid matching departure airport record are 
-- returned, preserving strict data continuity boundaries.


-- QUERY 2: Left Join - Departing Flight Volume Analysis per Airport
-- OBJECTIVE: Count all departing flights per airport, ensuring hubs with zero departures are included.
SELECT
    a.airport_name,
    COUNT(f.flight_id) AS departing_flights
FROM airport a
LEFT JOIN flights f ON f.departure_airport_id = a.airport_id
GROUP BY a.airport_id, a.airport_name   -- group by the key: names are not guaranteed unique
ORDER BY departing_flights DESC, a.airport_name;

-- MECHANICS: Outputs all rows from the left table (airport). Unmatched airports 
-- receive a default counting weight mapping value of 0.


-- QUERY 3: Left Join - Passenger Booking Coverage Audit
-- OBJECTIVE: List all registered passengers paired with their booking transaction IDs, if any.
SELECT
    CONCAT(p.first_name, ' ', p.last_name) AS passenger,
    b.booking_id
FROM passengers p
LEFT JOIN booking b ON p.passenger_id = b.passenger_id
ORDER BY p.passenger_id, b.booking_id;

-- MECHANICS: Retains 100% visibility of the passenger roster; unregistered 
-- or non-booking flyers show up with a blank transaction row marker.


-- QUERY 4: Full Outer Join - Airline and Scheduled Flight Cross-Audit
-- OBJECTIVE: Map all airlines to their scheduled flights, exposing orphan records on either side.
SELECT
    a.airline_name,
    f.flight_id
FROM airlines a
FULL OUTER JOIN flights f ON a.airline_id = f.airline_id
ORDER BY a.airline_name, f.flight_id;

-- MECHANICS: Combines left and right tables completely. Identifies airlines
-- without flights (Steppe Air in the seed data). Flights without an airline cannot
-- exist any more because flights.airline_id is NOT NULL with a foreign key.


-- QUERY 5: Cross Join - Cross-Border Combinatorial Destination Paths
-- OBJECTIVE: Generate every possible combination of airlines and foreign target destination countries.
SELECT
    a.airline_name,
    ar.country AS destination_country
FROM airlines a
CROSS JOIN airport ar
WHERE a.airline_country IS NOT NULL
  AND ar.country IS NOT NULL
  AND ar.country <> a.airline_country
ORDER BY a.airline_name, ar.country;

-- MECHANICS: Creates a Cartesian product pairing every single row from the 
-- airlines table with every single row from the airport matrix.


-- QUERY 6: Inner Join (Self-Join) - Concurrent Gate Departure Audits
-- OBJECTIVE: Locate separate flights departing from the same airport on the exact same date.
SELECT
    f1.flight_no AS flight_1,
    f2.flight_no AS flight_2,
    f1.departure_airport_id,
    CAST(f1.scheduled_departure AS DATE) AS departure_date
FROM flights f1
INNER JOIN flights f2 ON f1.departure_airport_id = f2.departure_airport_id
    AND CAST(f1.scheduled_departure AS DATE) = CAST(f2.scheduled_departure AS DATE)
    AND f1.flight_no < f2.flight_no;

-- MECHANICS: Compares a table against itself. The `<` constraint prevents 
-- duplicate reflective pairings and blocks a flight from pairing with itself.


-- QUERY 7: Multi-Table Inner Join - Comprehensive Passenger Manifest
-- OBJECTIVE: Trace an uninterrupted data chain linking passengers directly to their operating airlines.
SELECT
    CONCAT(p.first_name, ' ', p.last_name) AS passenger_fullname,
    f.flight_id,
    a.airline_name
FROM booking b
INNER JOIN passengers p ON p.passenger_id = b.passenger_id
INNER JOIN booking_flight bkf ON b.booking_id = bkf.booking_id
INNER JOIN flights f ON f.flight_id = bkf.flight_id
INNER JOIN airlines a ON f.airline_id = a.airline_id
WHERE b.status = 'Confirmed'          -- a manifest should not list cancelled bookings
ORDER BY f.flight_id, passenger_fullname;

-- MECHANICS: Connects 5 tables sequentially. A row drops out entirely if any 
-- piece of the structural constraint chain is broken or missing.


-- QUERY 8: Left Join - Airport Arrival Schedule Grid
-- OBJECTIVE: Map all global terminal positions to their inbound scheduled arrival dates.
SELECT
    a.airport_name,
    f.scheduled_arrival
FROM airport a
LEFT JOIN flights f ON a.airport_id = f.arrival_airport_id
ORDER BY a.airport_name, f.scheduled_arrival;

-- MECHANICS: Ensures full hub analytical evaluation; facilities experiencing 
-- no inbound traffic streams remain visible on the dashboard grid.


-- QUERY 9: Left Join - Seating Document Validation Link
-- OBJECTIVE: Verify physical seating assignments against their master booking transactions.
SELECT
    bp.boarding_pass_id,
    bp.seat,
    b.booking_id,
    b.passenger_id,
    b.created_at
FROM boarding_pass bp
LEFT JOIN booking b ON bp.booking_id = b.booking_id
WHERE b.booking_id IS NULL OR b.status <> 'Confirmed';

-- MECHANICS: Returns boarding passes with no booking or with a booking that is not
-- confirmed. An empty result means the data is clean. (Since booking_id is now
-- NOT NULL with a foreign key, only the "not confirmed" case can actually occur.)


-- QUERY 10: Complex Condition Manifest - 2026 Travel Audit
-- OBJECTIVE: Extract all passenger names and confirmed seats for flights scheduled in 2026.
SELECT
    CONCAT(p.first_name, ' ', p.last_name) AS passenger_fullname,
    f.flight_no,
    f.scheduled_departure,
    bp.seat
FROM passengers p
INNER JOIN booking b        ON p.passenger_id = b.passenger_id
INNER JOIN booking_flight bf ON b.booking_id = bf.booking_id
INNER JOIN flights f        ON bf.flight_id = f.flight_id
INNER JOIN boarding_pass bp ON bp.booking_id = b.booking_id
                           AND bp.flight_id  = f.flight_id   -- seat for THIS flight; without
                                                             -- this, connecting bookings multiply rows
WHERE b.status = 'Confirmed'
  AND f.scheduled_departure >= DATE '2026-01-01'               -- sargable: can use the index,
  AND f.scheduled_departure <  DATE '2027-01-01'               -- unlike EXTRACT(YEAR FROM ...)
ORDER BY f.scheduled_departure, bp.seat;

-- MECHANICS: Combines multi-layered structural validation joins with specific temporal 
-- scalar filters, capturing a highly targeted operational subset.
