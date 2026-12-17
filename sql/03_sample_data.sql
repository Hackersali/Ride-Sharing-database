-- =====================================================================
-- Ride-Sharing Database | 03_sample_data.sql
-- Fictional sample data (bulk inserts). Run after 02, so that the
-- triggers also check this data and calculate every fare.
-- =====================================================================
USE ride_sharing_db;

INSERT INTO Zones (zone_name) VALUES
('Mitte'),
('Kreuzberg'),
('Charlottenburg'),
('Prenzlauer Berg'),
('Neukoelln'),
('BER Airport'),
('Spandau'),
('Koepenick');

INSERT INTO Vehicle_Types (type_name, seats, base_fare, price_per_km, price_per_min) VALUES
('Economy', 4, 2.5, 1.1, 0.2),
('Comfort', 4, 4.0, 1.6, 0.3),
('Van', 7, 6.0, 2.1, 0.35),
('Electric', 4, 3.0, 1.25, 0.22);

INSERT INTO Vehicles (plate_number, model, vehicle_type_id) VALUES
('B-RS 1001', 'Toyota Corolla', 1),
('B-RS 1002', 'Skoda Octavia', 1),
('B-RS 1003', 'VW Golf', 1),
('B-RS 1004', 'Mercedes E-Class', 2),
('B-RS 1005', 'BMW 5 Series', 2),
('B-RS 1006', 'VW Transporter', 3),
('B-RS 1007', 'Tesla Model 3', 4),
('B-RS 1008', 'Hyundai Ioniq 5', 4),
('B-RS 1009', 'Ford Tourneo', 3);

INSERT INTO Drivers (first_name, last_name, email, license_number, hire_date, driver_status) VALUES
('Murat', 'Aydin', 'murat.aydin@rides.example', 'LIC-4100', '2023-03-01', 'Active'),
('Sabine', 'Krause', 'sabine.krause@rides.example', 'LIC-4137', '2023-06-15', 'Active'),
('Piotr', 'Nowak', 'piotr.nowak@rides.example', 'LIC-4174', '2024-01-10', 'Active'),
('Elena', 'Petrova', 'elena.petrova@rides.example', 'LIC-4211', '2024-04-22', 'Active'),
('Jonas', 'Becker', 'jonas.becker@rides.example', 'LIC-4248', '2024-09-05', 'Active'),
('Amira', 'Haddad', 'amira.haddad@rides.example', 'LIC-4285', '2025-02-17', 'Active'),
('Viktor', 'Lang', 'viktor.lang@rides.example', 'LIC-4322', '2025-05-30', 'Suspended'),
('Leonie', 'Schuster', 'leonie.schuster@rides.example', 'LIC-4359', '2026-11-20', 'Active');

INSERT INTO Driver_Vehicles (driver_id, vehicle_id, assigned_date) VALUES
(1, 1, '2023-03-01'),
(1, 4, '2023-03-01'),
(2, 2, '2023-06-15'),
(3, 3, '2024-01-10'),
(3, 6, '2024-01-10'),
(4, 7, '2024-04-22'),
(5, 5, '2024-09-05'),
(5, 1, '2024-09-05'),
(6, 8, '2025-02-17'),
(6, 7, '2025-02-17'),
(7, 2, '2025-05-30');

INSERT INTO Riders (first_name, last_name, email, phone_number, signup_date, referred_by) VALUES
('Hannah', 'Vogel', 'hannah.vogel@example.com', '+49 30 5550100', '2026-01-12', NULL),
('Daniel', 'Costa', 'daniel.costa@example.com', '+49 30 5550101', '2026-01-31', 1),
('Mia', 'Fischer', 'mia.fischer@example.com', '+49 30 5550102', '2026-02-19', 1),
('Omar', 'Saleh', 'omar.saleh@example.com', NULL, '2026-03-10', NULL),
('Clara', 'Neumann', 'clara.neumann@example.com', '+49 30 5550104', '2026-03-29', 2),
('Lukas', 'Hoffmann', 'lukas.hoffmann@example.com', '+49 30 5550105', '2026-04-17', NULL),
('Ines', 'Moreau', 'ines.moreau@example.com', '+49 30 5550106', '2026-05-06', 4),
('Tom', 'Walsh', 'tom.walsh@example.com', '+49 30 5550107', '2026-05-25', NULL),
('Yuki', 'Tanaka', 'yuki.tanaka@example.com', NULL, '2026-06-13', 4),
('Paula', 'Richter', 'paula.richter@example.com', '+49 30 5550109', '2026-07-02', 3),
('Niklas', 'Braun', 'niklas.braun@example.com', '+49 30 5550110', '2026-07-21', NULL),
('Sofia', 'Rossi', 'sofia.rossi@example.com', '+49 30 5550111', '2026-08-09', 1),
('Erik', 'Lund', 'erik.lund@example.com', NULL, '2026-08-28', NULL),
('Aylin', 'Demir', 'aylin.demir@example.com', '+49 30 5550113', '2026-09-16', 7),
('Max', 'Schulz', 'max.schulz@example.com', '+49 30 5550114', '2026-10-05', NULL);

INSERT INTO Routes (start_zone_id, end_zone_id, distance_km) VALUES
(1, 2, 4.2),
(2, 1, 4.5),
(1, 3, 7.8),
(3, 1, 7.6),
(1, 6, 26.5),
(6, 1, 27.0),
(4, 1, 3.9),
(2, 5, 3.4),
(5, 6, 18.2),
(6, 3, 29.4),
(3, 7, 9.1),
(4, 2, 6.8);

INSERT INTO Promo_Codes (promo_code, discount_percent, valid_from, valid_to) VALUES
('WELCOME20', 20, '2026-01-01', '2026-12-31'),
('AUTUMN10', 10, '2026-10-01', '2026-11-30'),
('AIRPORT15', 15, '2026-11-15', '2026-12-31'),
('SUMMER25', 25, '2026-06-01', '2026-08-31');

-- fare is left out on purpose: the trigger calculates it
INSERT INTO Trips (rider_id, route_id, driver_id, vehicle_id, promo_id, requested_at, pickup_at, dropoff_at, trip_status) VALUES
(12, 10, 4, 7, NULL, '2026-10-03 20:55:00', '2026-10-03 21:00:00', '2026-10-03 22:01:00', 'Completed'),
(3, 2, 4, 7, 1, '2026-10-04 20:40:00', '2026-10-04 20:45:00', '2026-10-04 20:57:00', 'Completed'),
(8, 10, 5, 5, NULL, '2026-10-06 07:38:00', '2026-10-06 07:50:00', '2026-10-06 08:35:00', 'Completed'),
(1, 1, 2, 2, 2, '2026-10-08 21:04:00', '2026-10-08 21:16:00', '2026-10-08 21:28:00', 'Completed'),
(10, 4, 4, 7, NULL, '2026-10-10 20:20:00', '2026-10-10 20:27:00', '2026-10-10 20:46:00', 'Completed'),
(5, 9, 4, 7, NULL, '2026-10-12 08:29:00', '2026-10-12 08:36:00', '2026-10-12 09:10:00', 'Completed'),
(5, 1, 1, 1, 1, '2026-10-13 12:32:00', NULL, NULL, 'Cancelled'),
(5, 8, 1, 1, NULL, '2026-10-15 18:06:00', '2026-10-15 18:09:00', '2026-10-15 18:20:00', 'Completed'),
(8, 8, 3, 3, NULL, '2026-10-17 07:30:00', '2026-10-17 07:42:00', '2026-10-17 07:54:00', 'Completed'),
(1, 6, 3, 3, NULL, '2026-10-19 15:21:00', '2026-10-19 15:30:00', '2026-10-19 16:25:00', 'Completed'),
(4, 2, 1, 1, 2, '2026-10-21 08:08:00', '2026-10-21 08:18:00', '2026-10-21 08:32:00', 'Completed'),
(12, 4, 4, 7, 1, '2026-10-23 09:43:00', '2026-10-23 09:48:00', '2026-10-23 10:06:00', 'Completed'),
(8, 9, 2, 2, NULL, '2026-10-24 18:07:00', '2026-10-24 18:14:00', '2026-10-24 18:55:00', 'Completed'),
(1, 4, 1, 4, NULL, '2026-10-26 15:56:00', '2026-10-26 16:08:00', '2026-10-26 16:27:00', 'Completed'),
(2, 4, 4, 7, NULL, '2026-10-28 08:02:00', '2026-10-28 08:05:00', '2026-10-28 08:25:00', 'Completed'),
(5, 8, NULL, NULL, NULL, '2026-10-30 17:53:00', NULL, NULL, 'Cancelled'),
(14, 5, 1, 4, 1, '2026-11-01 08:13:00', '2026-11-01 08:21:00', '2026-11-01 09:13:00', 'Completed'),
(11, 2, 3, 3, 2, '2026-11-03 09:37:00', '2026-11-03 09:42:00', '2026-11-03 09:55:00', 'Completed'),
(4, 4, 1, 1, NULL, '2026-11-04 12:52:00', '2026-11-04 13:01:00', '2026-11-04 13:22:00', 'Completed'),
(1, 2, 1, 1, NULL, '2026-11-06 08:26:00', '2026-11-06 08:37:00', '2026-11-06 08:52:00', 'Completed'),
(8, 5, 3, 6, NULL, '2026-11-08 12:47:00', '2026-11-08 12:54:00', '2026-11-08 13:44:00', 'Completed'),
(4, 12, 4, 7, 1, '2026-11-10 08:08:00', '2026-11-10 08:15:00', '2026-11-10 08:31:00', 'Completed'),
(1, 1, 2, 2, NULL, '2026-11-12 12:47:00', '2026-11-12 12:57:00', '2026-11-12 13:09:00', 'Completed'),
(5, 7, 4, 7, NULL, '2026-11-13 07:11:00', NULL, NULL, 'Cancelled'),
(2, 10, 3, 3, 3, '2026-11-15 08:23:00', '2026-11-15 08:35:00', '2026-11-15 09:20:00', 'Completed'),
(7, 6, 1, 1, 3, '2026-11-17 07:30:00', '2026-11-17 07:42:00', '2026-11-17 08:35:00', 'Completed'),
(5, 6, 1, 1, 3, '2026-11-19 20:04:00', '2026-11-19 20:08:00', '2026-11-19 20:58:00', 'Completed'),
(1, 2, 3, 6, NULL, '2026-11-21 17:47:00', '2026-11-21 17:51:00', '2026-11-21 18:05:00', 'Completed'),
(9, 1, 4, 7, NULL, '2026-11-23 08:55:00', '2026-11-23 09:07:00', '2026-11-23 09:20:00', 'Completed'),
(1, 1, 1, 1, NULL, '2026-11-24 18:37:00', '2026-11-24 18:41:00', '2026-11-24 18:55:00', 'Completed'),
(6, 8, 6, 7, NULL, '2026-11-26 18:46:00', '2026-11-26 18:56:00', '2026-11-26 19:08:00', 'Completed'),
(12, 1, 2, 2, 2, '2026-11-28 21:05:00', '2026-11-28 21:15:00', '2026-11-28 21:27:00', 'Completed'),
(11, 5, 1, 4, 3, '2026-11-30 08:31:00', '2026-11-30 08:38:00', '2026-11-30 09:21:00', 'Completed'),
(3, 6, 5, 1, 3, '2026-12-02 12:33:00', '2026-12-02 12:43:00', '2026-12-02 13:41:00', 'Completed'),
(5, 4, 5, 1, NULL, '2026-12-04 17:25:00', NULL, NULL, 'Cancelled'),
(3, 8, 2, 2, NULL, '2026-12-05 12:56:00', '2026-12-05 13:02:00', '2026-12-05 13:13:00', 'Completed'),
(1, 1, 2, 2, 1, '2026-12-07 20:22:00', '2026-12-07 20:26:00', '2026-12-07 20:39:00', 'Completed'),
(3, 9, 3, 6, 3, '2026-12-09 15:59:00', '2026-12-09 16:07:00', '2026-12-09 16:46:00', 'Completed'),
(1, 1, 2, 2, NULL, '2026-12-11 20:20:00', '2026-12-11 20:27:00', '2026-12-11 20:40:00', 'Completed'),
(14, 1, 5, 5, NULL, '2026-12-13 15:41:00', '2026-12-13 15:50:00', '2026-12-13 16:03:00', 'Completed'),
(5, 5, 2, 2, 3, '2026-12-17 17:40:00', '2026-12-17 17:48:00', NULL, 'In Progress'),
(8, 1, 4, 7, NULL, '2026-12-17 17:55:00', NULL, NULL, 'Accepted'),
(10, 7, NULL, NULL, NULL, '2026-12-17 18:02:00', NULL, NULL, 'Requested');

-- Every completed trip is paid except two, which stay open on purpose
INSERT INTO Payments (trip_id, payment_date, payment_method, amount)
SELECT trip_id, DATE(dropoff_at),
       ELT(1 + MOD(trip_id * 7, 5), 'Card', 'PayPal', 'Card', 'Apple Pay', 'Cash'),
       fare
FROM Trips
WHERE trip_status = 'Completed' AND trip_id NOT IN (31, 39);

INSERT INTO Ratings (trip_id, stars, rating_comment) VALUES
(1, 5, 'Smooth ride'),
(5, 5, NULL),
(8, 5, NULL),
(9, 4, NULL),
(10, 4, 'Good trip'),
(11, 5, 'Smooth ride'),
(12, 3, 'Car was a bit late'),
(13, 3, NULL),
(14, 4, 'Good trip'),
(15, 5, NULL),
(17, 3, NULL),
(18, 3, 'Car was a bit late'),
(21, 4, 'Good trip'),
(22, 4, 'Good trip'),
(25, 3, NULL),
(28, 4, 'Good trip'),
(29, 4, NULL),
(31, 5, 'Smooth ride'),
(33, 5, 'Smooth ride'),
(34, 3, 'Car was a bit late'),
(36, 4, NULL),
(37, 3, NULL),
(39, 3, 'Car was a bit late');

SELECT 'Riders' AS table_name, COUNT(*) AS row_count FROM Riders
UNION ALL SELECT 'Drivers', COUNT(*) FROM Drivers
UNION ALL SELECT 'Vehicles', COUNT(*) FROM Vehicles
UNION ALL SELECT 'Routes', COUNT(*) FROM Routes
UNION ALL SELECT 'Trips', COUNT(*) FROM Trips
UNION ALL SELECT 'Payments', COUNT(*) FROM Payments
UNION ALL SELECT 'Ratings', COUNT(*) FROM Ratings
UNION ALL SELECT 'Trip_Status_Log', COUNT(*) FROM Trip_Status_Log;
