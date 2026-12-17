-- =====================================================================
-- Ride-Sharing Database | 05_demo.sql
-- Live demonstration: INSERT, UPDATE, DELETE, procedures and triggers.
-- Run the statements ONE BY ONE in MySQL Workbench or DBeaver, because
-- Part 2 contains errors on purpose.
-- It changes data: run 01, 02 and 03 again to reset the database.
-- =====================================================================
USE ride_sharing_db;

-- ---------- PART 1: A COMPLETE TRIP ----------

-- 1.1 INSERT a new rider
INSERT INTO Riders (first_name, last_name, email, phone_number, signup_date, referred_by)
VALUES ('Nora', 'Keller', 'nora.keller@example.com', '+49 30 5550199', CURDATE(), 1);
SET @rider = LAST_INSERT_ID();

-- 1.2 The rider requests route 1 (Mitte to Kreuzberg) with a promo code
CALL RequestTrip(@rider, 1, 'WELCOME20', @trip);
SELECT trip_id, rider, driver, start_zone, end_zone, trip_status, fare
FROM vw_Trip_Details WHERE trip_id = @trip;

-- 1.3 Which Economy drivers are free?
CALL FindAvailableDrivers('Economy');

-- 1.4 Driver 3 accepts with vehicle 3, drives 12 minutes, and is paid
SET @t0 = NOW();
CALL AcceptTrip(@trip, 3, 3);
CALL StartTrip(@trip, @t0 + INTERVAL 5 MINUTE);
CALL CompleteTrip(@trip, @t0 + INTERVAL 17 MINUTE, 'Card');

-- 1.5 The trigger calculated the fare: (2.50 + 4.2*1.10 + 12*0.20) - 20% = 7.62
SELECT t.trip_id, t.trip_status, t.fare, p.payment_method, p.amount
FROM Trips t INNER JOIN Payments p ON t.trip_id = p.trip_id
WHERE t.trip_id = @trip;

-- 1.6 Every status change was logged automatically
SELECT trip_id, old_status, new_status FROM Trip_Status_Log
WHERE trip_id = @trip ORDER BY log_id;

-- ---------- PART 2: THE DATABASE REFUSES BAD DATA ----------
-- Each statement below must FAIL with the message in the comment.

-- 2.1 Error: Driver is already on another trip
CALL AcceptTrip(43, 2, 2);

-- 2.2 Error: Driver is suspended
CALL AcceptTrip(43, 7, 2);

-- 2.3 Error: foreign key fails, driver 3 is not assigned to vehicle 8
CALL AcceptTrip(43, 3, 8);

-- 2.4 Error: Rider already has an open trip
CALL RequestTrip(8, 2, NULL, @x);

-- 2.5 Error: Promo code is not valid on this date
CALL RequestTrip(6, 2, 'SUMMER25', @x);

-- 2.6 Error: This status change is not allowed
UPDATE Trips SET trip_status = 'Completed' WHERE trip_id = 43;

-- 2.7 Error: Only completed trips can be paid
INSERT INTO Payments (trip_id, payment_date, payment_method, amount)
VALUES (41, CURDATE(), 'Card', 30.00);

-- 2.8 Error: check constraint, stars must be between 1 and 5
INSERT INTO Ratings (trip_id, stars) VALUES (@trip, 6);

-- 2.9 Error: foreign key, a rider that other rows refer to cannot be deleted
DELETE FROM Riders WHERE rider_id = 1;

-- ---------- PART 3: UPDATE AND DELETE ----------

-- 3.1 Prices go up. Old fares do not change, because they are stored per trip
UPDATE Vehicle_Types SET price_per_km = 1.20 WHERE type_name = 'Economy';
SELECT trip_id, fare FROM Trips WHERE trip_id = @trip;

-- 3.2 Trip 43 is cancelled through the procedure
CALL CancelTrip(43);
SELECT trip_id, trip_status FROM Trips WHERE trip_id = 43;

-- 3.3 DELETE a promo code that was never used
DELETE FROM Promo_Codes WHERE promo_code = 'SUMMER25';
SELECT promo_code, valid_to FROM Promo_Codes;
