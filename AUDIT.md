# Technical Audit — airport_db

_Audit date: 2026-12-06 · Scope: Phase 3.5 (schema design, data integrity, query correctness, docs)_

## Initial condition
A PostgreSQL schema (10 tables), seed data, 20 queries and two business reports. The scripts
ran without errors, but:

* **5 of 20 queries returned no rows** on the project's own data.
* The README promised constraints that did not exist and ended mid-sentence.
* The reports quoted results the queries never produced.

## Problems found

### Schema
| # | Problem | Severity |
|---|---|---|
| 1 | Almost no `NOT NULL`: a flight could have no airline, airports or times; a booking could have no passenger or price | High |
| 2 | No `CHECK` constraints: negative prices, arrival before departure, a flight from an airport to itself, a 0 kg bag and a seat "000" were all accepted | High |
| 3 | No `UNIQUE` constraints: the same seat could be sold twice on a flight, duplicate passports were possible, and one booking could be linked to the same flight twice | High |
| 4 | README claims "rigorous cascade chains", but no FK had an `ON DELETE` rule | Medium |
| 5 | README claims "automatic temporal tracking", but `update_at` never changed on UPDATE (no trigger) | Medium |
| 6 | `baggage_check` stores both `booking_id` and `passenger_id` with independent FKs, so a check could name a passenger who does not own the booking | Medium |
| 7 | `boarding_pass` had no `flight_id`, so a connecting booking could not have one seat per flight | Medium |
| 8 | No indexes on foreign keys (PostgreSQL does not create them) | Low |
| 9 | Inconsistent naming: `update_at`, plus `created_date`/`update_date` in one table | Low |

### Seed data
| # | Problem |
|---|---|
| 10 | Flights with recorded actual times still had status "Scheduled" |
| 11 | Sentinel values: seat `'000'` and a 0.00 kg bag for a cancelled booking, plus `price = 0.00` for a cancellation, which lost the original fare |
| 12 | Too little data for the queries: no route had 5 bookings, and no platform had 2 bookings above average |

### Queries
| # | Query | Problem |
|---|---|---|
| 13 | joins Q1 | Filters May **2023** while all data is 2026, so 0 rows. `BETWEEN '…-01' AND '…-31'` on a TIMESTAMP also drops everything after 00:00 on the last day |
| 14 | joins Q10 | Filters **2024**, so 0 rows. `EXTRACT(YEAR …)` cannot use an index. Without joining the boarding pass to the flight, connecting bookings multiply rows |
| 15 | joins Q2, analytics Q2/Q4/Q5/Q10 | `GROUP BY name` instead of the key; names are not unique |
| 16 | analytics Q1/Q3/Q4/Q5/Q7 | Cancelled bookings were included in revenue and price averages |
| 17 | analytics Q3, Q5 | Returned 0 rows (see #12) |
| 18 | analytics Q10 | INNER JOIN hid airlines with 0 flights from a "leaderboard" |
| 19 | several | No `ORDER BY`, so output order was undefined |

### Documentation
| # | Problem |
|---|---|
| 20 | README cut off inside an unclosed code block; clone URL was a placeholder |
| 21 | Report 1 called a $0.00 cancellation a "pricing anomaly" found by a query that actually returned 0 rows |
| 22 | Report 2 showed a Gate A1 "next flight at 08:30" that did not exist in the data, and claimed Pardubice had the most arrivals (all airports had 1) |

## Fixes
* **Schema rewritten:**
  * `NOT NULL` on required columns;
  * `CHECK` for prices, weights, seat format, time order, status/time consistency and allowed enum values;
  * `UNIQUE` on (flight, seat), (booking, flight), (country, passport), airline code and (flight_no, departure);
  * explicit `ON DELETE CASCADE/RESTRICT`;
  * composite FK `baggage_check(booking_id, passenger_id)` → `booking`;
  * `boarding_pass.flight_id`;
  * 9 indexes;
  * `updated_at` trigger on all tables;
  * consistent column names;
  * `iata_code` on airports.
* **Seed data** rebuilt in one transaction:
  * 10 passengers, 5 airports, 3 airlines, 7 flights, 12 bookings (incl. a repeat customer and a connecting itinerary);
  * statuses consistent with times;
  * no sentinel values.
* **Queries:**
  * correct date ranges with half-open intervals;
  * group by keys;
  * filter `status = 'Confirmed'` for money metrics (`FILTER` for mixed counts);
  * LEFT JOIN for the leaderboard;
  * deterministic `ORDER BY`;
  * window queries order by `created_at`;
  * new query 11 for on-time performance.
* **Reports** rewritten from actual query output.
* **README** completed (setup, structure, tests) and its claims now match the schema.

## Tests performed
`tests/run_tests.sh` (also runs in GitHub Actions against PostgreSQL 16):
* builds a fresh database from `schema.sql` + `seed_data.sql`;
* runs all 21 queries with `ON_ERROR_STOP`;
* **fails if any query returns 0 rows** (except the data-quality audit, where empty means clean);
* runs **14 negative tests**, each of which must be rejected: negative price, unknown platform, missing passenger, arrival before departure, same-airport flight, "Arrived" without times, double-booked seat, invalid seat, 0 kg bag, a baggage check for a passenger who doesn't own the booking, duplicate passport, duplicate booking–flight link, deleting a referenced airport, missing name;
* runs **2 behaviour tests**: the `updated_at` trigger fires, and deleting a booking cascades.

Result: 21/21 queries return rows, 16/16 tests pass.

## Remaining limitations
* Sample data is tiny (12 bookings), so report figures demonstrate the method, not real trends.
* IDs are explicit `INT` values so the seed is readable. For production, use
  `GENERATED ALWAYS AS IDENTITY`.
* Passport numbers are personal data. A real system would need encryption at rest and role-based access.
