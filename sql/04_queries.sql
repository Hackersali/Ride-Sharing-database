-- =====================================================================
-- Ride-Sharing Database | 04_queries.sql
-- Queries that answer real questions about the service.
-- Read-only: can be run as often as needed.
-- =====================================================================
USE ride_sharing_db;

-- ---------- A. FILTERING AND SORTING ----------

-- Q1: Trips that are open right now
SELECT trip_id, rider_id, driver_id, requested_at, trip_status
FROM Trips
WHERE trip_status IN ('Requested', 'Accepted', 'In Progress')
ORDER BY requested_at;

-- Q2: Riders without a phone number (NULL handling)
SELECT rider_id, first_name, last_name, email
FROM Riders
WHERE phone_number IS NULL;

-- Q3: The five most expensive trips in November 2026
SELECT trip_id, requested_at, fare
FROM Trips
WHERE requested_at BETWEEN '2026-11-01 00:00:00' AND '2026-11-30 23:59:59'
  AND trip_status = 'Completed'
ORDER BY fare DESC
LIMIT 5;

-- Q4: Vehicles made by Volkswagen (pattern matching)
SELECT plate_number, model FROM Vehicles WHERE model LIKE 'VW%';

-- ---------- B. JOINS ----------

-- Q5: INNER JOIN over several tables. Zones is joined twice,
--     once for the start and once for the end of the route
SELECT t.trip_id,
       CONCAT(r.first_name, ' ', r.last_name) AS rider,
       CONCAT(d.first_name, ' ', d.last_name) AS driver,
       zs.zone_name AS start_zone,
       ze.zone_name AS end_zone,
       t.fare
FROM Trips t
INNER JOIN Riders r  ON t.rider_id = r.rider_id
INNER JOIN Drivers d ON t.driver_id = d.driver_id
INNER JOIN Routes ro ON t.route_id = ro.route_id
INNER JOIN Zones zs  ON ro.start_zone_id = zs.zone_id
INNER JOIN Zones ze  ON ro.end_zone_id = ze.zone_id
WHERE t.requested_at >= '2026-12-01'
ORDER BY t.trip_id;

-- Q6: LEFT JOIN: riders who signed up but never requested a trip
SELECT r.rider_id, r.first_name, r.last_name, r.signup_date
FROM Riders r
LEFT JOIN Trips t ON r.rider_id = t.rider_id
WHERE t.trip_id IS NULL;

-- Q7: RIGHT JOIN: every promo code and how often it was used
SELECT p.promo_code, p.discount_percent, COUNT(t.trip_id) AS times_used
FROM Trips t
RIGHT JOIN Promo_Codes p ON t.promo_id = p.promo_id
GROUP BY p.promo_id, p.promo_code, p.discount_percent
ORDER BY times_used DESC;

-- Q8: SELF JOIN: who invited whom
SELECT CONCAT(a.first_name, ' ', a.last_name) AS new_rider,
       CONCAT(b.first_name, ' ', b.last_name) AS invited_by
FROM Riders a
INNER JOIN Riders b ON a.referred_by = b.rider_id
ORDER BY invited_by, new_rider;

-- Q9: FULL JOIN (simulated with UNION): drivers without a vehicle
--     and vehicles without a driver, in one list
SELECT CONCAT(d.first_name, ' ', d.last_name) AS driver, v.plate_number
FROM Drivers d
LEFT JOIN Driver_Vehicles dv ON d.driver_id = dv.driver_id
LEFT JOIN Vehicles v         ON dv.vehicle_id = v.vehicle_id
WHERE v.vehicle_id IS NULL
UNION
SELECT CONCAT(d.first_name, ' ', d.last_name), v.plate_number
FROM Drivers d
RIGHT JOIN Driver_Vehicles dv ON d.driver_id = dv.driver_id
RIGHT JOIN Vehicles v         ON dv.vehicle_id = v.vehicle_id
WHERE d.driver_id IS NULL;

-- Q10: CROSS JOIN: price list. Every vehicle type with two example routes
--      from Mitte, before the price per minute is added
SELECT vt.type_name, ze.zone_name AS destination, ro.distance_km,
       ROUND(vt.base_fare + ro.distance_km * vt.price_per_km, 2) AS price_without_minutes
FROM Vehicle_Types vt
CROSS JOIN Routes ro
INNER JOIN Zones ze ON ro.end_zone_id = ze.zone_id
WHERE ro.route_id IN (1, 5)
ORDER BY destination, price_without_minutes;

-- ---------- C. AGGREGATION AND GROUPING ----------

-- Q11: Key figures of the whole service
SELECT COUNT(*)                        AS all_trips,
       SUM(trip_status = 'Completed')  AS completed,
       SUM(trip_status = 'Cancelled')  AS cancelled,
       SUM(fare)                       AS total_fares,
       ROUND(AVG(fare), 2)             AS average_fare,
       MIN(fare)                       AS cheapest,
       MAX(fare)                       AS most_expensive
FROM Trips;

-- Q12: Trips and fares per month
SELECT DATE_FORMAT(requested_at, '%Y-%m') AS trip_month,
       COUNT(*)  AS completed_trips,
       SUM(fare) AS total_fares
FROM Trips
WHERE trip_status = 'Completed'
GROUP BY DATE_FORMAT(requested_at, '%Y-%m')
ORDER BY trip_month;

-- Q13: Fares per vehicle type
SELECT vt.type_name, COUNT(*) AS trips, SUM(t.fare) AS total_fares,
       ROUND(AVG(t.fare), 2) AS average_fare
FROM Trips t
INNER JOIN Vehicles v       ON t.vehicle_id = v.vehicle_id
INNER JOIN Vehicle_Types vt ON v.vehicle_type_id = vt.vehicle_type_id
WHERE t.trip_status = 'Completed'
GROUP BY vt.vehicle_type_id, vt.type_name
ORDER BY total_fares DESC;

-- Q14: HAVING: drivers with at least 5 rated trips, best average first
SELECT CONCAT(d.first_name, ' ', d.last_name) AS driver,
       COUNT(ra.trip_id)       AS rated_trips,
       ROUND(AVG(ra.stars), 2) AS average_stars
FROM Drivers d
INNER JOIN Trips t    ON d.driver_id = t.driver_id
INNER JOIN Ratings ra ON t.trip_id = ra.trip_id
GROUP BY d.driver_id, d.first_name, d.last_name
HAVING COUNT(ra.trip_id) >= 5
ORDER BY average_stars DESC;

-- Q15: CASE: group riders by what they have spent so far
SELECT CONCAT(r.first_name, ' ', r.last_name) AS rider,
       COALESCE(SUM(t.fare), 0) AS spent,
       CASE
           WHEN COALESCE(SUM(t.fare), 0) >= 100 THEN 'Gold'
           WHEN COALESCE(SUM(t.fare), 0) >= 50  THEN 'Silver'
           ELSE 'Basic'
       END AS rider_level
FROM Riders r
LEFT JOIN Trips t ON r.rider_id = t.rider_id AND t.trip_status = 'Completed'
GROUP BY r.rider_id, r.first_name, r.last_name
ORDER BY spent DESC;

-- ---------- D. SUBQUERIES, DATES AND BUSINESS CHECKS ----------

-- Q16: Completed trips that nobody has paid yet
SELECT t.trip_id, CONCAT(r.first_name, ' ', r.last_name) AS rider, r.email, t.fare
FROM Trips t
INNER JOIN Riders r  ON t.rider_id = r.rider_id
LEFT JOIN Payments p ON t.trip_id = p.trip_id
WHERE t.trip_status = 'Completed' AND p.payment_id IS NULL;

-- Q17: Trips that cost more than the average trip on the same route
SELECT t.trip_id, t.route_id, t.fare
FROM Trips t
WHERE t.fare > (SELECT AVG(t2.fare) FROM Trips t2 WHERE t2.route_id = t.route_id)
ORDER BY t.route_id, t.fare DESC
LIMIT 8;

-- Q18: Average waiting time and driving time per driver, in minutes
SELECT CONCAT(d.first_name, ' ', d.last_name) AS driver,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, t.requested_at, t.pickup_at)), 1) AS avg_wait,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, t.pickup_at, t.dropoff_at)), 1)   AS avg_drive
FROM Trips t
INNER JOIN Drivers d ON t.driver_id = d.driver_id
WHERE t.trip_status = 'Completed'
GROUP BY d.driver_id, d.first_name, d.last_name
ORDER BY avg_wait;

-- Q19: Busiest pick-up zones
SELECT z.zone_name, COUNT(*) AS pickups
FROM Trips t
INNER JOIN Routes ro ON t.route_id = ro.route_id
INNER JOIN Zones z   ON ro.start_zone_id = z.zone_id
WHERE t.trip_status = 'Completed'
GROUP BY z.zone_id, z.zone_name
ORDER BY pickups DESC, z.zone_name;

-- Q20: Data check: stored payments must match stored fares (expected: 0 rows)
SELECT t.trip_id, t.fare, p.amount
FROM Trips t
INNER JOIN Payments p ON t.trip_id = p.trip_id
WHERE p.amount <> t.fare;

-- ---------- E. A MISTAKE WORTH SHOWING: JOIN FAN-OUT ----------

-- Q21a: WRONG. A driver with two vehicles is matched twice for every trip,
--       so the fares are counted twice
SELECT CONCAT(d.first_name, ' ', d.last_name) AS driver,
       COUNT(DISTINCT dv.vehicle_id) AS vehicles, SUM(t.fare) AS wrong_total
FROM Drivers d
INNER JOIN Driver_Vehicles dv ON d.driver_id = dv.driver_id
INNER JOIN Trips t            ON d.driver_id = t.driver_id
GROUP BY d.driver_id, d.first_name, d.last_name
ORDER BY d.driver_id;

-- Q21b: CORRECT. The vehicles are counted in a separate subquery
SELECT CONCAT(d.first_name, ' ', d.last_name) AS driver,
       (SELECT COUNT(*) FROM Driver_Vehicles dv
        WHERE dv.driver_id = d.driver_id) AS vehicles,
       SUM(t.fare) AS correct_total
FROM Drivers d
INNER JOIN Trips t ON d.driver_id = t.driver_id
GROUP BY d.driver_id, d.first_name, d.last_name
ORDER BY d.driver_id;
