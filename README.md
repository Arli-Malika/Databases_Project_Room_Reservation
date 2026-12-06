# StudyRoom AUCA: University Study Room Reservation System

Final project, Databases course (PostgreSQL). A database for booking university study rooms, with time slots,
room capacity and user roles, plus a small web application that shows the system working.

* Concept: [docs/concept.md](docs/concept.md)
* ER diagram: `docs/er_diagram.png` (made with the pgAdmin ERD Tool)
* Normalization (1NF to 3NF): [docs/normalization.md](docs/normalization.md)
* Backup and recovery: [docs/backup_strategy.md](docs/backup_strategy.md)
* SQL injection demo and protection: [docs/sql_injection.md](docs/sql_injection.md)

## What the database enforces

| Requirement | Implementation |
| --- | --- |
| Time slot logic | table `time_slots`, partial unique index `uq_room_date_slot_active`, building hours check |
| Room capacity | `rooms.capacity` + trigger `check_reservation_rules` |
| User roles | table `roles` (limits, level), `rooms.min_role_id`, PostgreSQL roles `app_user` / `report_reader` |

## Repository structure

```
sql/        numbered scripts, run in order in the pgAdmin Query Tool
data/       CSV files for \copy
backup/     backup.ps1, restore.ps1 (dumps are not committed)
app/        Flask web application
docs/       concept, ER diagram, normalization, backup, SQL injection
screenshots/ screenshots for the presentation
```

## Setup (Windows, PowerShell, PostgreSQL 18, pgAdmin 4)

Get the project:

```powershell
git clone https://github.com/Arli-Malika/Databases_Project_Room_Reservation.git
cd Databases_Project_Room_Reservation
```

Run the scripts in **pgAdmin Query Tool** (Open File, then F5) in this order:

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

Step 4 in PowerShell (from the project folder):

```powershell
psql -U postgres -d study_rooms_db -f sql/04_import_csv.sql
```

After step 11 set your own passwords in pgAdmin (never commit them):

```sql
ALTER ROLE app_user PASSWORD 'choose-your-own-password';
```

## Run the web application

```powershell
cd app
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
$env:DB_USER = "app_user"
$env:DB_PASSWORD = Read-Host "app_user password"
python app.py
```

Open http://127.0.0.1:5000. Pick a user on the first page (a student, a teacher or the admin).

### SQL injection demo

```powershell
$env:DEMO_VULNERABLE = "1"
python app.py
```

Open the "SQL injection demo" page. To show the data theft attack, restart the app with `$env:DB_USER = "postgres"`
(the insecure setup), then again with `app_user` (the protected setup). Details: [docs/sql_injection.md](docs/sql_injection.md).

## Backup and restore

```powershell
.\backup\backup.ps1
.\backup\restore.ps1 -DumpFile .\backup\dumps\study_rooms_db_<time>.dump
```

## Lab skills used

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
| 12 | Querying data | WHERE, LIKE/ILIKE, CASE, EXISTS, CTE in queries and in the app |
| 13 | Aggregate functions | GROUP BY, HAVING, window functions, admin dashboard |
| 14 | Joining tables | JOINs in `08_advanced_queries.sql`, `v_reservation_details`; indexes in `10_indexing.sql` |
| 15 | Advanced querying | subqueries, views, functions, triggers |
| 16 | Transactions and ACID | `09_transactions.sql` (COMMIT, ROLLBACK, SAVEPOINT, isolation) |
| 17 | Import, export, backup | `04_import_csv.sql`, `backup/`, `docs/backup_strategy.md` |
