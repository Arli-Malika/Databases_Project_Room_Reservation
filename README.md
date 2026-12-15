# University Study Room Reservation System

Final project, Databases course (COM-213, Fall 2026), American University of Central Asia.

* Author: Malika Arli 
* Email:am12527@auca.kg
* Course: Database, COM-213, Fall 2026
* Database: PostgreSQL 18
* Tools: PostgreSQL, pgAdmin 4 (Query Tool, ERD Tool), psql, Python (Flask) for the demo app, Git, GitHub

## 1. Project Overview

A database for booking university study rooms, with time slots, room capacity and user roles.

Students and teachers find a free room for a date, a time slot and a group size. The database itself refuses wrong bookings: a taken slot, too many people, a role without access to the room, a weekly limit. Every change to a booking is kept in an audit log.

The project focuses on database design, data integrity, SQL queries, transactions, indexing, security roles, and backup and recovery. It is a database project: a small Flask web application is added only to show the database working from the user side.

* Concept: [docs/concept.md](docs/concept.md)
* ER diagram: `docs/er_diagram.png` (made with the pgAdmin ERD Tool)
* Data dictionary: [docs/data_dictionary.md](docs/data_dictionary.md)
* Normalization (1NF to 3NF): [docs/normalization.md](docs/normalization.md)
* Backup and recovery: [docs/backup_strategy.md](docs/backup_strategy.md)
* SQL injection demo and protection: [docs/sql_injection.md](docs/sql_injection.md)
* Oracle Academy certificates: [oracle_certificates/](oracle_certificates/README.md)

## 2. Database Architecture

The database contains nine tables.

| Table | Description |
| --- | --- |
| `roles` | User roles with booking limits and a level |
| `users` | Students, faculty members and administrators |
| `buildings` | University buildings with opening hours |
| `rooms` | Study rooms with capacity, type and the minimum role allowed to book |
| `amenities` | Room equipment |
| `room_amenities` | Many-to-many link between rooms and equipment |
| `time_slots` | Fixed grid of bookable periods in one day |
| `reservations` | One room, one date, one time slot |
| `reservation_log` | Audit trail filled automatically by a trigger |

## 3. What the database enforces

| Requirement | Implementation |
| --- | --- |
| Time slot logic | table `time_slots`, partial unique index `uq_room_date_slot_active`, building hours check |
| Room capacity | `rooms.capacity` + trigger `check_reservation_rules` |
| User roles | table `roles` (limits, level), `rooms.min_role_id`, PostgreSQL roles `app_user` / `report_reader` |

## 4. Repository Structure

```
sql/            numbered scripts
data/           CSV files for \copy
backup/         backup.ps1, restore.ps1
app/            Flask demo application
docs/           concept, ER diagram, normalization, backup, SQL injection
screenshots/    screenshots of important commands being executed
oracle_certificates/   Oracle Academy certificates and course hours
```

| # | Script | Where | Content |
| --- | --- | --- | --- |
| 1 | `sql/01_create_database.sql` | database `postgres` | creates `study_rooms_db` |
| 2 | `sql/02_schema.sql` | `study_rooms_db` | 9 tables, constraints, indexes |
| 3 | `sql/03_seed.sql` | `study_rooms_db` | reference data and rooms |
| 4 | `sql/04_import_csv.sql` | **psql** (uses `\copy`) | users and room equipment from CSV |
| 5 | `sql/05_views_functions_triggers.sql` | `study_rooms_db` | triggers, view, functions |
| 6 | `sql/06_seed_reservations.sql` | `study_rooms_db` | sample bookings |
| 7 | `sql/07_basic_queries.sql` | `study_rooms_db` | basic queries |
| 8 | `sql/08_advanced_queries.sql` | `study_rooms_db` | advanced queries |
| 9 | `sql/09_transactions.sql` | `study_rooms_db` | transaction demos |
| 10 | `sql/10_indexing.sql` | `study_rooms_db` | indexing demo with EXPLAIN ANALYZE |
| 11 | `sql/11_security_roles.sql` | `study_rooms_db` | least-privilege roles |

## 5. Backup and restore

```powershell
.\backup\backup.ps1
.\backup\restore.ps1 -DumpFile .\backup\dumps\study_rooms_db_<time>.dump
```

Dumps and role files are never committed to GitHub. Details: [docs/backup_strategy.md](docs/backup_strategy.md).

## 6. Demo web application

A small Flask application (`app/`) shows the database from the user side: find a free room, book it, see your bookings. All rules are checked by the database, not by the application. The application connects as `app_user`.

Run it in PowerShell from the `app` folder (the first time also `pip install -r requirements.txt` and create `.env` from `.env.example` with your database user and password; `.env` is not committed):

```powershell
Get-Content .env | ForEach-Object { if ($_ -match '^\s*([^#=\s]+)\s*=\s*(.*)$') { Set-Item -Path "Env:$($matches[1])" -Value $matches[2].Trim() } }
python app.py
```
Open http://127.0.0.1:5000.

### SQL injection demo

Start the application with `$env:DEMO_VULNERABLE = "1"` before `python app.py`, then open the page **SQL injection demo**. The same input goes to a vulnerable query (string concatenation) and a safe one (parameterised query). Try `zzz' OR 1=1 --` and `zzz' UNION SELECT user_id, email, student_id, 'x' FROM users --`. Explanation and protection layers: [docs/sql_injection.md](docs/sql_injection.md).
## 7. Indexing and Performance

| Query | Before index | After index | Plan change |
| --- | --- | --- | --- |
| booking_date = '2026-03-15' (300 000 rows) | 89.747 ms | 1.202 ms | Parallel Seq Scan -> Bitmap Index Scan (idx_bench_booking_date) |
| room_id + booking_date + slot_id | 1.475 ms | 0.123 ms | Bitmap Scan on date index with filter -> Bitmap Index Scan (idx_bench_room_date_slot) |


## 8. Oracle Academy certificates

Completed Oracle Academy courses, with Completed and Duration screenshots, are in [oracle_certificates/](oracle_certificates/README.md). Total: 19h 40m.

## 9. Laboratory topics

| Lab | Topic | Where in the project |
| --- | --- | --- |
| 1 | Relational databases | `docs/concept.md`, entities and relationships |
| 2 | PostgreSQL and pgAdmin | all scripts are run in pgAdmin; ERD Tool diagram |
| 3 | psql commands | `04_import_csv.sql`, `\dt`, `\d`, `\du`, `\i` |
| 4 | First SQL query | `07_basic_queries.sql` |
| 5 | Databases | `01_create_database.sql` |
| 6 | Tables, data types, constraints | `02_schema.sql` (CHECK, NOT NULL, UNIQUE, DEFAULT) |
| 7 | Primary keys | SERIAL keys, composite key in `room_amenities` |
| 8 | Foreign keys | relationships 1:N and M:N, `ON DELETE` rules |
| 9 | Design and normalization | `docs/normalization.md`, ER diagram |
| 10 | Viewing structure | `07_basic_queries.sql` (information_schema), `\d` |
| 11 | Basic data operations | `03_seed.sql`, `06_seed_reservations.sql`, INSERT/UPDATE/DELETE, `\copy` |
| 12 | Querying data | WHERE, LIKE/ILIKE, CASE, EXISTS, CTE |
| 13 | Aggregate functions | GROUP BY, HAVING, window functions |
| 14 | Joining tables | JOINs in `08_advanced_queries.sql`, `v_reservation_details`; indexes in `10_indexing.sql` |
| 15 | Advanced querying | subqueries, views, functions, triggers |
| 16 | Transactions and ACID | `09_transactions.sql` (COMMIT, ROLLBACK, SAVEPOINT, isolation) |
| 17 | Import, export, backup | `04_import_csv.sql`, `backup/`, `docs/backup_strategy.md` |
