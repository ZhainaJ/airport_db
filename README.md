# Airport Operations & Passenger Booking Database System

## Project Overview
This repository contains a normalized (3NF) relational database schema for airport operations. Built using **PostgreSQL**, the system accurately models the interconnected operational lifecycle of commercial aviation, including flight management, global airport routing, passenger bookings, financial transactions, luggage weights, and airport security audits. 

The primary goal of this project is to demonstrate strong data modeling fundamentals, robust referential integrity, and structural schema design suitable for production-level database management or enterprise data analytics.

---

## Core Database Architecture
The database is structured into 10 highly interconnected tables handling data normalization, transactional integrity, and comprehensive audit tracking.

### 1. Flight & Aviation Logistics
* **`Airlines`**: Maps airline operators, industry standard codes, and countries of origin.
* **`Airport`**: Establishes global aviation hubs with precise geographic positioning (City, State, Country).
* **`Flights`**: The core operational table linking airlines to departure/arrival airports, tracking designated terminal gates, and comparing `scheduled` versus `actual` operational timelines.

### 2. Passenger & Transaction Ecosystem
* **`Passengers`**: Stores sensitive traveler demographic metadata, including contact foundations, date of birth, citizenship profiles, and passport identifiers.
* **`Booking`**: Captures passenger ticket transactions, filtering sales performance by platform channels, processing tracking states, and cataloging financial valuations (`price`).
* **`Booking_Flight`**: A dedicated junction table resolving the many-to-many relationship between individual bookings and scheduled flights.
* **`Boarding_Pass`**: Seat assignment for one booking on one flight (a connecting booking gets one pass per flight; a seat can be taken only once per flight).

### 3. Safety, Security & Baggage Auditing
* **`Baggage`**: Tracks physical baggage allowances, recording exact weight thresholds in kilograms (`weight_in_kg`) associated with specific passenger bookings.
* **`Baggage_Check`**: Compliance ledger of luggage checks. A composite foreign key `(booking_id, passenger_id)` guarantees the passenger really owns the booking.
* **`Security_Check`**: A dedicated checkpoint logging table auditing security screening verification results (`check_result`) per traveler prior to boarding area entry.

---

## Technical Database Features
* **Referential integrity with explicit delete rules.** Deleting a booking cascades to its boarding passes, baggage and check logs. Airports, airlines and passengers that are still referenced cannot be deleted (`ON DELETE RESTRICT`).
* **Business rules enforced by the database** through `NOT NULL`, `UNIQUE` and `CHECK` constraints:
  * prices ≥ 0, bag weight 0–100 kg;
  * arrival after departure, and departure airport ≠ arrival airport;
  * flight status consistent with actual times;
  * allowed values for statuses, platforms and check results;
  * valid seat format, no double-booked seat on a flight;
  * unique passport per country, unique airline code, unique flight number per departure time.
* **Audit timestamps.** Every table has `created_at` and `updated_at`. A trigger refreshes `updated_at` on every `UPDATE`.
* **Indexes on every foreign key** and on `(departure_airport_id, scheduled_departure)` for date-range queries. PostgreSQL does not index foreign keys automatically.
* **Exact numeric types:** `NUMERIC(8,2)` for prices, `NUMERIC(5,2)` for baggage weight.

---

## Data Schema Quick Reference

| Table | Primary key | Foreign keys | Key fields |
| :--- | :--- | :--- | :--- |
| `airlines` | `airline_id` | — | `airline_code` (unique), `airline_name` |
| `airport` | `airport_id` | — | `iata_code` (unique), `airport_name`, `country`, `city` |
| `flights` | `flight_id` | `airline_id`, `departure_airport_id`, `arrival_airport_id` | `flight_no`, `scheduled_departure`, `status` |
| `passengers` | `passenger_id` | — | `first_name`, `last_name`, `passport_number` |
| `booking` | `booking_id` | `passenger_id` | `booking_platform`, `status`, `price` |
| `booking_flight` | `booking_flight_id` | `booking_id`, `flight_id` | unique (booking, flight) |
| `boarding_pass` | `boarding_pass_id` | `booking_id`, `flight_id` | `seat` (unique per flight) |
| `baggage` | `baggage_id` | `booking_id` | `weight_in_kg` |
| `baggage_check` | `baggage_check_id` | `(booking_id, passenger_id)` → `booking` | `check_result` |
| `security_check` | `security_check_id` | `passenger_id` | `check_result` |

---

## Repository Structure
```
database/schema.sql            tables, constraints, indexes, trigger
database/seed_data.sql         sample data (5 airports, 3 airlines, 7 flights, 12 bookings)
queries/01_relational_joins.sql    10 join patterns (inner, left, full, cross, self, multi-table)
queries/02_advanced_analytics.sql  11 analytics queries (aggregation, HAVING + subquery, window functions)
reports/                       business reports written from the query results
tests/run_tests.sh             builds a fresh DB, runs every query and the constraint tests
```

## Setup
Requires PostgreSQL 13+.

```bash
git clone https://github.com/ZhainaJ/airport_db.git
cd airport_db
createdb airport_db
psql -d airport_db -f database/schema.sql
psql -d airport_db -f database/seed_data.sql
psql -d airport_db -f queries/01_relational_joins.sql
```

## Tests
```bash
tests/run_tests.sh
```
The script creates a temporary database and runs every query, failing if any query returns
no rows. Then it runs 16 constraint and behaviour tests: invalid data such as a negative
price, a double-booked seat or a flight arriving before it departs must be rejected. The
same script runs in GitHub Actions on every push.
