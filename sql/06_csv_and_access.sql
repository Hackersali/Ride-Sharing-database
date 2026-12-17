-- =====================================================================
-- Ride-Sharing Database | 06_csv_and_access.sql  (optional)
-- CSV import, ALTER TABLE, and a read-only user.
-- For LOCAL INFILE add OPT_LOCAL_INFILE=1 in the connection settings
-- (Edit Connection > Advanced > Others) and change the path below.
-- =====================================================================
USE ride_sharing_db;
SET GLOBAL local_infile = 1;

LOAD DATA LOCAL INFILE '/PATH/ride-sharing-database/data/new_riders.csv'
INTO TABLE Riders
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(first_name, last_name, email, phone_number, signup_date);

SELECT rider_id, first_name, last_name, signup_date
FROM Riders ORDER BY rider_id DESC LIMIT 3;

-- The structure can be changed later without losing data
ALTER TABLE Vehicles ADD COLUMN color VARCHAR(20) DEFAULT 'not set';
SELECT vehicle_id, model, color FROM Vehicles LIMIT 3;
ALTER TABLE Vehicles DROP COLUMN color;

-- An analyst may read the data but never change it. Choose your own password
CREATE USER IF NOT EXISTS 'ride_analyst'@'localhost' IDENTIFIED BY 'ChangeThis_123';
GRANT SELECT ON ride_sharing_db.* TO 'ride_analyst'@'localhost';
SHOW GRANTS FOR 'ride_analyst'@'localhost';
