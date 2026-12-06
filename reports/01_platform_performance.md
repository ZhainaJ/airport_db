# Business Intelligence Report: Booking Platform Performance

_Source: `queries/02_advanced_analytics.sql` (queries 1, 3, 4) on `database/seed_data.sql`.
Sample data: 12 bookings, so the figures illustrate the method, not market conclusions._

## Executive summary
The analysis compares three sales channels (Website, Mobile App and Agency Portal) on
volume, average ticket price and price spread. Cancelled bookings are counted for volume
but **excluded from revenue and price averages**.

## 1. Channel volume and pricing (query 1)

| Platform | Bookings | Cancelled | Avg confirmed price |
|---|---|---|---|
| Website | 7 | 1 | $412.58 |
| Mobile App | 3 | 0 | $351.67 |
| Agency Portal | 2 | 0 | $565.00 |

* **Website** is the volume channel: 7 of 12 bookings, and the only cancellation.
* **Agency Portal** has the highest average ticket ($565), with low volume and high value
  (corporate or bundled trips).
* **Mobile App** has the lowest average ticket ($351.67) and the narrowest price range.

## 2. Above-benchmark channels (query 3: HAVING + scalar subquery)
Only channels with at least 2 confirmed bookings **and** an average above the global
confirmed average ($423.68) pass the filter. Only **Agency Portal** qualifies:
2 bookings, $1,130 revenue, prices $510–$620, spread $110.

## 3. Premium carriers (query 4)
Both operating airlines average above the global confirmed price: Nuli Air $436.67 and
Anyn Airways $430.06. Booking 1012 is a connecting itinerary (Nuli + Anyn), so it counts
toward both carriers.

## 4. How cancellations are stored
An earlier version stored cancelled bookings with `price = 0.00`. That lost the original
fare and pulled the Website average down to $210, which made a normal cancellation look
like a "pricing anomaly". Now a cancelled booking keeps its fare, its `status` says it is
cancelled, and revenue queries filter on `status = 'Confirmed'`. A `CHECK (price >= 0)`
constraint blocks negative prices.

## 5. Recommendations
1. **Grow agency volume.** It is the highest-value channel.
2. **Investigate website cancellations** once enough data exists to compute a cancellation rate per channel.
3. **Report revenue from confirmed bookings only**, as all the queries now do.
