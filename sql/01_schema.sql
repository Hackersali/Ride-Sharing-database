-- =====================================================================
-- Ride-Sharing Database | 01_schema.sql
-- Creates the schema and all tables. Run this file first.
-- WARNING: drops and recreates ride_sharing_db.
-- =====================================================================
DROP SCHEMA IF EXISTS ride_sharing_db;
CREATE SCHEMA ride_sharing_db;
USE ride_sharing_db;

-- City zones where a trip can start or end
CREATE TABLE Zones (
    zone_id    INT AUTO_INCREMENT PRIMARY KEY,
    zone_name  VARCHAR(50) NOT NULL UNIQUE
);

-- Price list: every vehicle belongs to one type
CREATE TABLE Vehicle_Types (
    vehicle_type_id INT AUTO_INCREMENT PRIMARY KEY,
    type_name       VARCHAR(30)  NOT NULL UNIQUE,
    seats           INT          NOT NULL,
    base_fare       DECIMAL(6,2) NOT NULL,
    price_per_km    DECIMAL(6,2) NOT NULL,
    price_per_min   DECIMAL(6,2) NOT NULL,
    CHECK (seats BETWEEN 1 AND 8),
    CHECK (base_fare >= 0 AND price_per_km > 0 AND price_per_min >= 0)
);

CREATE TABLE Vehicles (
    vehicle_id      INT AUTO_INCREMENT PRIMARY KEY,
    plate_number    VARCHAR(15) NOT NULL UNIQUE,
    model           VARCHAR(50) NOT NULL,
    vehicle_type_id INT         NOT NULL,
    FOREIGN KEY (vehicle_type_id) REFERENCES Vehicle_Types(vehicle_type_id)
);

CREATE TABLE Drivers (
    driver_id      INT AUTO_INCREMENT PRIMARY KEY,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    email          VARCHAR(100) NOT NULL UNIQUE,
    license_number VARCHAR(20)  NOT NULL UNIQUE,
    hire_date      DATE         NOT NULL,
    driver_status  ENUM('Active','Suspended') NOT NULL DEFAULT 'Active'
);

-- Junction table (M:M): a driver may use several vehicles,
-- and a vehicle may be shared by several drivers
CREATE TABLE Driver_Vehicles (
    driver_id     INT  NOT NULL,
    vehicle_id    INT  NOT NULL,
    assigned_date DATE NOT NULL,
    PRIMARY KEY (driver_id, vehicle_id),
    FOREIGN KEY (driver_id)  REFERENCES Drivers(driver_id),
    FOREIGN KEY (vehicle_id) REFERENCES Vehicles(vehicle_id)
);

-- referred_by points back to Riders (unary relationship)
CREATE TABLE Riders (
    rider_id     INT AUTO_INCREMENT PRIMARY KEY,
    first_name   VARCHAR(50)  NOT NULL,
    last_name    VARCHAR(50)  NOT NULL,
    email        VARCHAR(100) NOT NULL UNIQUE,
    phone_number VARCHAR(20),
    signup_date  DATE         NOT NULL,
    referred_by  INT,
    FOREIGN KEY (referred_by) REFERENCES Riders(rider_id)
);

-- A route is a directed pair of zones: two foreign keys to Zones
CREATE TABLE Routes (
    route_id      INT AUTO_INCREMENT PRIMARY KEY,
    start_zone_id INT          NOT NULL,
    end_zone_id   INT          NOT NULL,
    distance_km   DECIMAL(5,1) NOT NULL,
    UNIQUE (start_zone_id, end_zone_id),
    CHECK (distance_km > 0),
    CHECK (start_zone_id <> end_zone_id),
    FOREIGN KEY (start_zone_id) REFERENCES Zones(zone_id),
    FOREIGN KEY (end_zone_id)   REFERENCES Zones(zone_id)
);

CREATE TABLE Promo_Codes (
    promo_id         INT AUTO_INCREMENT PRIMARY KEY,
    promo_code       VARCHAR(20) NOT NULL UNIQUE,
    discount_percent INT         NOT NULL,
    valid_from       DATE        NOT NULL,
    valid_to         DATE        NOT NULL,
    CHECK (discount_percent BETWEEN 1 AND 100),
    CHECK (valid_to >= valid_from)
);

-- Central table. Driver and vehicle stay NULL until a driver accepts.
CREATE TABLE Trips (
    trip_id      INT AUTO_INCREMENT PRIMARY KEY,
    rider_id     INT      NOT NULL,
    route_id     INT      NOT NULL,
    driver_id    INT,
    vehicle_id   INT,
    promo_id     INT,
    requested_at DATETIME NOT NULL,
    pickup_at    DATETIME,
    dropoff_at   DATETIME,
    trip_status  ENUM('Requested','Accepted','In Progress','Completed','Cancelled')
                 NOT NULL DEFAULT 'Requested',
    fare         DECIMAL(8,2),
    CONSTRAINT chk_trip_pickup  CHECK (pickup_at  >= requested_at),
    CONSTRAINT chk_trip_dropoff CHECK (dropoff_at >  pickup_at),
    CONSTRAINT chk_trip_driver  CHECK (trip_status IN ('Requested','Cancelled')
                                       OR (driver_id IS NOT NULL AND vehicle_id IS NOT NULL)),
    CONSTRAINT chk_trip_done    CHECK (trip_status <> 'Completed'
                                       OR (dropoff_at IS NOT NULL AND fare IS NOT NULL)),
    FOREIGN KEY (rider_id) REFERENCES Riders(rider_id),
    FOREIGN KEY (route_id) REFERENCES Routes(route_id),
    FOREIGN KEY (promo_id) REFERENCES Promo_Codes(promo_id),
    -- composite key: the driver must really be assigned to this vehicle
    FOREIGN KEY (driver_id, vehicle_id) REFERENCES Driver_Vehicles(driver_id, vehicle_id),
    INDEX idx_trip_status (trip_status)
);

-- 1:1 with Trips (trip_id is UNIQUE)
CREATE TABLE Payments (
    payment_id     INT AUTO_INCREMENT PRIMARY KEY,
    trip_id        INT           NOT NULL UNIQUE,
    payment_date   DATE          NOT NULL,
    payment_method ENUM('Card','PayPal','Apple Pay','Cash') NOT NULL,
    amount         DECIMAL(8,2)  NOT NULL,
    CHECK (amount >= 0),
    FOREIGN KEY (trip_id) REFERENCES Trips(trip_id)
);

-- 1:1 with Trips (trip_id is both primary and foreign key)
CREATE TABLE Ratings (
    trip_id        INT PRIMARY KEY,
    stars          INT NOT NULL,
    rating_comment VARCHAR(255),
    CHECK (stars BETWEEN 1 AND 5),
    FOREIGN KEY (trip_id) REFERENCES Trips(trip_id)
);

-- Audit table, filled only by triggers
CREATE TABLE Trip_Status_Log (
    log_id     INT AUTO_INCREMENT PRIMARY KEY,
    trip_id    INT NOT NULL,
    old_status VARCHAR(20),
    new_status VARCHAR(20) NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (trip_id) REFERENCES Trips(trip_id)
);

SHOW TABLES;
