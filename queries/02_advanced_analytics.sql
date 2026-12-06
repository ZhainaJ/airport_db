-- PROJECT: Airport Operations & Passenger Booking Database System
-- FILE: queries/02_advanced_analytics.sql
-- DESCRIPTION: Advanced business intelligence and window analytics scripts

-- QUERY 1: Platform Metrics Aggregation
-- OBJECTIVE: Analyze transaction distributions across different booking channels.
SELECT
    booking_platform,
    COUNT(*)                                                AS total_bookings,
    COUNT(*) FILTER (WHERE status = 'Cancelled')            AS cancelled,
    ROUND(AVG(price) FILTER (WHERE status = 'Confirmed'), 2) AS avg_ticket_price
FROM booking
GROUP BY booking_platform
ORDER BY total_bookings DESC;

-- MECHANICS: Groups by channel. Cancelled bookings are counted, but excluded from the
-- price average with FILTER, so a cancellation does not drag the average down.


-- QUERY 2: Destination Traffic Volume
-- OBJECTIVE: Measure terminal performance based on total inbound flight arrivals.
SELECT 
    a.airport_name, 
    COUNT(f.flight_id) AS arrived_flights
FROM flights f
INNER JOIN airport a ON f.arrival_airport_id = a.airport_id
WHERE f.status = 'Arrived'
GROUP BY a.airport_id, a.airport_name
ORDER BY arrived_flights DESC;

-- MECHANICS: Uses a relational link to consolidate flight histories into discrete 
-- aggregate volume counters per global aviation hub.


-- QUERY 3: High-Performing Platform Filter (Subquery & HAVING)
-- OBJECTIVE: Isolate active channels processing metrics above global benchmarks.
SELECT
    booking_platform,
    COUNT(*)                     AS total_bookings,
    SUM(price)                   AS revenue,
    MIN(price)                   AS min_price,
    MAX(price)                   AS max_price,
    ROUND(AVG(price), 2)         AS avg_price,
    (MAX(price) - MIN(price))    AS price_spread
FROM booking
WHERE status = 'Confirmed'
GROUP BY booking_platform
HAVING COUNT(*) >= 2
   AND AVG(price) > (SELECT AVG(price) FROM booking WHERE status = 'Confirmed');

-- MECHANICS: Employs a nested scalar subquery inside a HAVING filter to dynamically 
-- drop platforms that underperform compared to the global enterprise baseline.


-- QUERY 4: Premium Carrier Identification
-- OBJECTIVE: Locate airlines whose pricing tier exceeds the global standard.
SELECT
    al.airline_name,
    ROUND(AVG(b.price), 2) AS avg_ticket_price
FROM airlines al
INNER JOIN flights f ON al.airline_id = f.airline_id
INNER JOIN booking_flight bf ON f.flight_id = bf.flight_id
INNER JOIN booking b ON bf.booking_id = b.booking_id
WHERE b.status = 'Confirmed'
GROUP BY al.airline_id, al.airline_name
HAVING AVG(b.price) > (SELECT AVG(price) FROM booking WHERE status = 'Confirmed');
-- NOTE: a connecting booking (e.g. 1012) counts toward every airline it flies with.

-- MECHANICS: Traces paths from carrier definitions to ticket sales tables, using 
-- conditional evaluations to pinpoint premium flight options.


-- QUERY 5: Revenue Optimization - Top 10 Routes
-- OBJECTIVE: Highlight the 10 most profitable travel corridors with proven volume.
SELECT 
    dep.airport_name || ' -> ' || arr.airport_name AS route,
    COUNT(b.booking_id) AS total_bookings,
    SUM(b.price) AS revenue
FROM flights f
INNER JOIN airport dep ON f.departure_airport_id = dep.airport_id
INNER JOIN airport arr ON f.arrival_airport_id = arr.airport_id
INNER JOIN booking_flight bf ON f.flight_id = bf.flight_id
INNER JOIN booking b ON bf.booking_id = b.booking_id
WHERE b.status = 'Confirmed'
GROUP BY dep.airport_id, dep.airport_name, arr.airport_id, arr.airport_name
HAVING COUNT(b.booking_id) >= 5
ORDER BY revenue DESC
LIMIT 10;

-- MECHANICS: String concatenation merges geographic endpoints. The results are 
-- mathematically ordered by total yields and truncated via a row-count constraint.

-- QUERY 6: Window Function - Passenger Purchase Chronology
-- OBJECTIVE: Sequentially number transactions for every unique flyer profile.
SELECT 
    CONCAT(p.first_name, ' ', p.last_name) AS passenger_fullname,
    b.booking_id,
    b.created_at,
    ROW_NUMBER() OVER (PARTITION BY p.passenger_id ORDER BY b.created_at, b.booking_id) AS booking_no
FROM passengers p
INNER JOIN booking b ON p.passenger_id = b.passenger_id
ORDER BY p.passenger_id, booking_no;

-- MECHANICS: `ROW_NUMBER()` initializes an ordered sequence starting from 1 
-- for each customer window, tracking chronological purchasing habits over time.


-- QUERY 7: Window Function - Internal Flight Ticket Ranking
-- OBJECTIVE: Rank ticket sales values inside each individual flight compartment.
SELECT 
    bf.flight_id,
    b.booking_id,
    b.price AS ticket_price,
    RANK() OVER (PARTITION BY bf.flight_id ORDER BY b.price DESC) AS price_rank
FROM booking_flight bf
INNER JOIN booking b ON bf.booking_id = b.booking_id
WHERE b.status = 'Confirmed'
ORDER BY bf.flight_id, price_rank;

-- MECHANICS: `RANK()` isolates transaction details by `flight_id` boundaries, assigning 
-- positions by cost. Duplicate values receive identical ranks, leaving a gap for subsequent positions.


-- QUERY 8: Window Function - Look-Ahead Gate Departure Timelines
-- OBJECTIVE: Map consecutive departures at the same terminal gate to prevent scheduling conflicts.
SELECT
    departure_airport_id,
    departing_gate,
    flight_no,
    scheduled_departure,
    LEAD(scheduled_departure) OVER (
        PARTITION BY departure_airport_id, departing_gate 
        ORDER BY scheduled_departure
    ) AS next_departure
FROM flights
WHERE status <> 'Cancelled'
ORDER BY departure_airport_id, departing_gate, scheduled_departure;

-- MECHANICS: `LEAD()` reaches forward into the next row of the window partition, providing 
-- a clear chronological preview of downstream gate commitments.


-- QUERY 9: Window Function - Look-Behind Carrier Operational Cadence
-- OBJECTIVE: Check elapsed timeline intervals between sequential flights for each airline.
SELECT 
    airline_id, 
    flight_id, 
    scheduled_departure,
    LAG(scheduled_departure) OVER (
        PARTITION BY airline_id
        ORDER BY scheduled_departure
    ) AS previous_departure,
    scheduled_departure - LAG(scheduled_departure) OVER (
        PARTITION BY airline_id
        ORDER BY scheduled_departure
    ) AS gap_since_previous
FROM flights
ORDER BY airline_id, scheduled_departure;

-- MECHANICS: `LAG()` pulls values from the preceding data record within the 
-- airline boundary partition to analyze fleet turnaround pacing.


-- QUERY 10: Nested Window Analysis - Fleet Capacity Leaderboard
-- OBJECTIVE: Calculate absolute flight volumes per carrier and rank them globally.
SELECT 
    airline_name, 
    flight_count,
    RANK() OVER (ORDER BY flight_count DESC) AS airline_rank
FROM (
    SELECT 
        al.airline_name, 
        COUNT(f.flight_id) AS flight_count
    FROM airlines al
    LEFT JOIN flights f ON al.airline_id = f.airline_id   -- keep airlines with 0 flights
    GROUP BY al.airline_id, al.airline_name
) operational_summary
ORDER BY airline_rank, airline_name;

-- MECHANICS: An inner summary inline-view pre-aggregates flights per carrier name. 
-- The outer layer applies global analytical ranking based on total operating volumes.


-- QUERY 11: On-Time Performance
-- OBJECTIVE: Measure departure and arrival delays per airline (operated flights only).
SELECT
    al.airline_name,
    COUNT(*)                                                                    AS operated_flights,
    ROUND(AVG(EXTRACT(EPOCH FROM f.actual_departure - f.scheduled_departure) / 60), 1) AS avg_dep_delay_min,
    ROUND(AVG(EXTRACT(EPOCH FROM f.actual_arrival   - f.scheduled_arrival)   / 60), 1) AS avg_arr_delay_min,
    COUNT(*) FILTER (WHERE f.actual_arrival - f.scheduled_arrival > INTERVAL '15 minutes') AS late_arrivals_15min
FROM flights f
INNER JOIN airlines al ON al.airline_id = f.airline_id
WHERE f.status = 'Arrived'
GROUP BY al.airline_id, al.airline_name
ORDER BY avg_arr_delay_min DESC;

-- MECHANICS: Subtracting timestamps gives an INTERVAL; EXTRACT(EPOCH ...) / 60 turns it
-- into minutes. "Late" follows the common 15-minute industry threshold.
