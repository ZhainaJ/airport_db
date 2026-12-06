# Operational Summary Report: Airport Throughput & Scheduling

_Source: `queries/01_relational_joins.sql` (queries 2, 6) and `queries/02_advanced_analytics.sql`
(queries 2, 5, 8, 9, 11) on `database/seed_data.sql` (7 flights, 5 operated)._

## 1. Hub traffic (query 2 in each file)
| Airport | Departures | Arrived flights |
|---|---|---|
| Nursultan Nazarbayev International (NQZ) | 4 | 1 |
| Pardubice (PED) | 2 | 2 |
| Glasgow Prestwick (PIK) | 1 | 1 |
| Almaty (ALA) | 0 | 1 |
| Prague (PRG) | 0 | 0 |

* **Astana (NQZ)** is the main departure hub. **Pardubice** receives the most arrivals (2).
* **Prague** has no traffic yet. The LEFT JOIN keeps it visible with a count of 0.

## 2. Highest-revenue route (query 5)
Only routes with at least 5 confirmed bookings qualify. **NQZ → Pardubice** is the only one:
7 bookings over three flights (AN-101 twice, AN-103), $2,940.50 revenue.
It is a candidate for added frequency.

## 3. Gate scheduling (query 8: `LEAD()`)
| Airport | Gate | Flight | Scheduled departure | Next departure at this gate |
|---|---|---|---|---|
| NQZ | A1 | AN-101 | 2026-06-15 06:00 | 2026-06-15 08:30 |
| NQZ | A1 | AN-103 | 2026-06-15 08:30 | 2026-12-20 06:00 |

Gate A1 at Astana has two departures 2.5 hours apart on 15 June. The self-join (query 6
in file 01) flags the same pair as same-airport, same-day departures. AN-103 left 11
minutes late, so the turnaround buffer at A1 is the first thing to watch.

## 4. On-time performance (query 11)
| Airline | Operated flights | Avg departure delay | Avg arrival delay | Arrivals > 15 min late |
|---|---|---|---|---|
| Anyn Airways | 4 | 12.0 min | 8.0 min | 1 (AN-205, +31 min) |
| Nuli Air | 1 | −2.0 min | 5.0 min | 0 |

## 5. Recommendations
1. Add a frequency on **NQZ → PED**, the only route above the 5-booking threshold.
2. Review gate A1 turnaround at NQZ during morning peaks.
3. Track the overnight **AN-205 (PIK → NQZ)**, the only arrival more than 15 minutes late.
