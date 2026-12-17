# Ride-Sharing Database

A relational MySQL database for a small ride-sharing service: riders, drivers, vehicles, routes, trips, payments and ratings.
University project for module B103 (Gisma University of Applied Sciences).

- **Report:** [docs/Project_Report.pdf](docs/Project_Report.pdf)

## ER diagram

![ER diagram](docs/er_diagram.png)

## What it does

- 12 tables in third normal form, connected with primary and foreign keys
- Fares are calculated inside the database by a function and a trigger
- Triggers reject double bookings, suspended drivers, expired promo codes and wrong payments
- Stored procedures cover a whole trip: request, accept, start, complete, cancel
- More than 20 queries with joins, grouping, subqueries and data checks

## How to run it

Needs MySQL 8.0.16 or newer (older versions ignore CHECK constraints). Open the files in MySQL Workbench or DBeaver and run them in this order:

| File | Content |
|---|---|
| `sql/01_schema.sql` | Schema and tables. **Drops an existing `ride_sharing_db`** |
| `sql/02_routines.sql` | Function, view, triggers, procedures |
| `sql/03_sample_data.sql` | Fictional sample data |
| `sql/04_queries.sql` | Queries (read-only) |
| `sql/05_demo.sql` | Live demo. Run one statement at a time, Part 2 contains planned errors |
| `sql/06_csv_and_access.sql` | Optional: CSV import, ALTER TABLE, read-only user |

Or in a terminal:

```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_routines.sql
mysql -u root -p < sql/03_sample_data.sql
mysql -u root -p -t < sql/04_queries.sql
```

## Example

```sql
CALL RequestTrip(6, 1, 'WELCOME20', @trip);
CALL FindAvailableDrivers('Economy');
CALL AcceptTrip(@trip, 3, 3);
```

## Other files

- `docs/db_diagram.dbml`: diagram code for [dbdiagram.io](https://dbdiagram.io/d)
- `docs/query_outputs.txt`: real output of the queries
- `data/new_riders.csv`: example file for the CSV import
