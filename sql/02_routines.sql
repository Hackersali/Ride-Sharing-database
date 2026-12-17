-- =====================================================================
-- Ride-Sharing Database | 02_routines.sql
-- Function, view, triggers and stored procedures. Run after 01.
-- =====================================================================
USE ride_sharing_db;

DELIMITER //

-- ---------------------------------------------------------------------
-- FUNCTION: fare = (base + km * price + minutes * price) - promo discount
-- ---------------------------------------------------------------------
CREATE FUNCTION CalculateFare(p_vehicle INT, p_route INT, p_minutes INT, p_promo INT)
RETURNS DECIMAL(8,2)
READS SQL DATA
BEGIN
    DECLARE v_fare     DECIMAL(10,4);
    DECLARE v_discount INT DEFAULT 0;

    SELECT vt.base_fare + r.distance_km * vt.price_per_km + p_minutes * vt.price_per_min
    INTO   v_fare
    FROM   Vehicles v
    INNER JOIN Vehicle_Types vt ON v.vehicle_type_id = vt.vehicle_type_id
    INNER JOIN Routes r         ON r.route_id = p_route
    WHERE  v.vehicle_id = p_vehicle;

    IF p_promo IS NOT NULL THEN
        SELECT discount_percent INTO v_discount FROM Promo_Codes WHERE promo_id = p_promo;
    END IF;

    RETURN ROUND(v_fare * (100 - v_discount) / 100, 2);
END //

-- ---------------------------------------------------------------------
-- Shared rules for a trip. Called by both the INSERT and UPDATE trigger,
-- so each rule is written only once. p_trip is NULL for a new trip.
-- ---------------------------------------------------------------------
CREATE PROCEDURE CheckTripRules(
    IN p_trip INT, IN p_rider INT, IN p_driver INT, IN p_vehicle INT, IN p_promo INT,
    IN p_requested DATETIME, IN p_status VARCHAR(20))
BEGIN
    -- Rule 1: a rider can have only one open trip
    IF p_status IN ('Requested','Accepted','In Progress') AND EXISTS (
        SELECT 1 FROM Trips
        WHERE rider_id = p_rider AND trip_status IN ('Requested','Accepted','In Progress')
          AND (p_trip IS NULL OR trip_id <> p_trip)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Rider already has an open trip';
    END IF;

    IF p_status IN ('Accepted','In Progress') THEN
        -- Rule 2: a suspended driver cannot take trips
        IF EXISTS (SELECT 1 FROM Drivers
                   WHERE driver_id = p_driver AND driver_status = 'Suspended') THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Driver is suspended';
        END IF;
        -- Rule 3: a driver can have only one active trip
        IF EXISTS (SELECT 1 FROM Trips
                   WHERE driver_id = p_driver AND trip_status IN ('Accepted','In Progress')
                     AND (p_trip IS NULL OR trip_id <> p_trip)) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Driver is already on another trip';
        END IF;
        -- Rule 4: a shared vehicle cannot be used by two drivers at once
        IF EXISTS (SELECT 1 FROM Trips
                   WHERE vehicle_id = p_vehicle AND trip_status IN ('Accepted','In Progress')
                     AND (p_trip IS NULL OR trip_id <> p_trip)) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vehicle is already in use';
        END IF;
    END IF;

    -- Rule 5: a promo code must be valid on the day of the request
    IF p_promo IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM Promo_Codes
        WHERE promo_id = p_promo AND DATE(p_requested) BETWEEN valid_from AND valid_to) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Promo code is not valid on this date';
    END IF;
END //

-- ---------------------------------------------------------------------
-- TRIGGERS on Trips
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_trips_before_insert
BEFORE INSERT ON Trips
FOR EACH ROW
BEGIN
    CALL CheckTripRules(NULL, NEW.rider_id, NEW.driver_id, NEW.vehicle_id, NEW.promo_id,
                        NEW.requested_at, NEW.trip_status);
    SET NEW.fare = NULL;          -- the fare is never typed in by hand
    IF NEW.trip_status = 'Completed' THEN
        SET NEW.fare = CalculateFare(NEW.vehicle_id, NEW.route_id,
            TIMESTAMPDIFF(MINUTE, NEW.pickup_at, NEW.dropoff_at), NEW.promo_id);
    END IF;
END //

CREATE TRIGGER trg_trips_before_update
BEFORE UPDATE ON Trips
FOR EACH ROW
BEGIN
    -- Finished trips are history and cannot be changed
    IF OLD.trip_status IN ('Completed','Cancelled') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A finished trip cannot be changed';
    END IF;
    -- Only these status changes are allowed
    IF NEW.trip_status <> OLD.trip_status AND NOT (
           (OLD.trip_status = 'Requested'   AND NEW.trip_status IN ('Accepted','Cancelled'))
        OR (OLD.trip_status = 'Accepted'    AND NEW.trip_status IN ('In Progress','Cancelled'))
        OR (OLD.trip_status = 'In Progress' AND NEW.trip_status = 'Completed')) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This status change is not allowed';
    END IF;

    CALL CheckTripRules(NEW.trip_id, NEW.rider_id, NEW.driver_id, NEW.vehicle_id, NEW.promo_id,
                        NEW.requested_at, NEW.trip_status);
    SET NEW.fare = NULL;
    IF NEW.trip_status = 'Completed' THEN
        SET NEW.fare = CalculateFare(NEW.vehicle_id, NEW.route_id,
            TIMESTAMPDIFF(MINUTE, NEW.pickup_at, NEW.dropoff_at), NEW.promo_id);
    END IF;
END //

-- Audit trail: log the first status and every later change
CREATE TRIGGER trg_trips_after_insert
AFTER INSERT ON Trips
FOR EACH ROW
BEGIN
    INSERT INTO Trip_Status_Log (trip_id, old_status, new_status)
    VALUES (NEW.trip_id, NULL, NEW.trip_status);
END //

CREATE TRIGGER trg_trips_after_update
AFTER UPDATE ON Trips
FOR EACH ROW
BEGIN
    IF OLD.trip_status <> NEW.trip_status THEN
        INSERT INTO Trip_Status_Log (trip_id, old_status, new_status)
        VALUES (NEW.trip_id, OLD.trip_status, NEW.trip_status);
    END IF;
END //

-- ---------------------------------------------------------------------
-- TRIGGERS on Payments and Ratings
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_payments_before_insert
BEFORE INSERT ON Payments
FOR EACH ROW
BEGIN
    DECLARE v_fare DECIMAL(8,2);
    SELECT fare INTO v_fare FROM Trips
    WHERE trip_id = NEW.trip_id AND trip_status = 'Completed';
    IF v_fare IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only completed trips can be paid';
    END IF;
    IF NEW.amount <> v_fare THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment must equal the trip fare';
    END IF;
END //

CREATE TRIGGER trg_ratings_before_insert
BEFORE INSERT ON Ratings
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Trips
                   WHERE trip_id = NEW.trip_id AND trip_status = 'Completed') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only completed trips can be rated';
    END IF;
END //

-- ---------------------------------------------------------------------
-- STORED PROCEDURES: the life of a trip
-- ---------------------------------------------------------------------
CREATE PROCEDURE RequestTrip(
    IN p_rider INT, IN p_route INT, IN p_promo_code VARCHAR(20), OUT p_trip INT)
BEGIN
    DECLARE v_promo INT DEFAULT NULL;
    IF p_promo_code IS NOT NULL THEN
        SELECT promo_id INTO v_promo FROM Promo_Codes WHERE promo_code = p_promo_code;
        IF v_promo IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown promo code';
        END IF;
    END IF;
    INSERT INTO Trips (rider_id, route_id, promo_id, requested_at)
    VALUES (p_rider, p_route, v_promo, NOW());
    SET p_trip = LAST_INSERT_ID();
END //

-- Drivers who are active, free, and have a vehicle of the wanted type
CREATE PROCEDURE FindAvailableDrivers(IN p_type_name VARCHAR(30))
BEGIN
    SELECT d.driver_id, CONCAT(d.first_name, ' ', d.last_name) AS driver,
           v.vehicle_id, v.model, v.plate_number
    FROM Drivers d
    INNER JOIN Driver_Vehicles dv ON d.driver_id = dv.driver_id
    INNER JOIN Vehicles v         ON dv.vehicle_id = v.vehicle_id
    INNER JOIN Vehicle_Types vt   ON v.vehicle_type_id = vt.vehicle_type_id
    WHERE vt.type_name = p_type_name
      AND d.driver_status = 'Active'
      AND NOT EXISTS (SELECT 1 FROM Trips t
                      WHERE (t.driver_id = d.driver_id OR t.vehicle_id = v.vehicle_id)
                        AND t.trip_status IN ('Accepted','In Progress'))
    ORDER BY d.driver_id;
END //

-- FOR UPDATE locks the driver row, so two riders cannot get
-- the same driver at the same moment
CREATE PROCEDURE AcceptTrip(IN p_trip INT, IN p_driver INT, IN p_vehicle INT)
BEGIN
    DECLARE v_driver INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
        SELECT driver_id INTO v_driver FROM Drivers WHERE driver_id = p_driver FOR UPDATE;
        UPDATE Trips
        SET driver_id = p_driver, vehicle_id = p_vehicle, trip_status = 'Accepted'
        WHERE trip_id = p_trip;
    COMMIT;
END //

CREATE PROCEDURE StartTrip(IN p_trip INT, IN p_pickup DATETIME)
BEGIN
    UPDATE Trips SET pickup_at = p_pickup, trip_status = 'In Progress'
    WHERE trip_id = p_trip;
END //

-- Finishes the trip and takes the payment in ONE transaction
CREATE PROCEDURE CompleteTrip(IN p_trip INT, IN p_dropoff DATETIME, IN p_method VARCHAR(20))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
        UPDATE Trips SET dropoff_at = p_dropoff, trip_status = 'Completed'
        WHERE trip_id = p_trip;
        INSERT INTO Payments (trip_id, payment_date, payment_method, amount)
        SELECT trip_id, DATE(p_dropoff), p_method, fare FROM Trips WHERE trip_id = p_trip;
    COMMIT;
END //

CREATE PROCEDURE CancelTrip(IN p_trip INT)
BEGIN
    UPDATE Trips SET trip_status = 'Cancelled' WHERE trip_id = p_trip;
END //

DELIMITER ;

-- ---------------------------------------------------------------------
-- VIEW: one readable row per trip
-- ---------------------------------------------------------------------
CREATE VIEW vw_Trip_Details AS
SELECT t.trip_id,
       CONCAT(r.first_name, ' ', r.last_name) AS rider,
       CONCAT(d.first_name, ' ', d.last_name) AS driver,
       vt.type_name,
       zs.zone_name AS start_zone,
       ze.zone_name AS end_zone,
       ro.distance_km,
       t.requested_at, t.trip_status, t.fare
FROM Trips t
INNER JOIN Riders r  ON t.rider_id = r.rider_id
INNER JOIN Routes ro ON t.route_id = ro.route_id
INNER JOIN Zones zs  ON ro.start_zone_id = zs.zone_id
INNER JOIN Zones ze  ON ro.end_zone_id = ze.zone_id
LEFT JOIN Drivers d        ON t.driver_id = d.driver_id
LEFT JOIN Vehicles v       ON t.vehicle_id = v.vehicle_id
LEFT JOIN Vehicle_Types vt ON v.vehicle_type_id = vt.vehicle_type_id;
