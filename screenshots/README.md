# Screenshots for the presentation

| File | What is on the screen | Slide topic |
| --- | --- | --- |
| `01_er_diagram.png` | ER diagram from pgAdmin ERD Tool | Database design |
| `02_pgadmin_db.png` | `study_rooms_db` in the pgAdmin tree | Setup |
| `03_dt_tables.png` | `\dt` and `\d reservations` in psql | Schema |
| `04_copy_csv.png` | output of `04_import_csv.sql` (rows loaded) | Data |
| `05_capacity_error.png` | booking more people than the capacity: error | Capacity |
| `06_double_booking_error.png` | booking a taken slot: unique index error | Time slots |
| `07_role_error.png` | student booking the seminar room: error | Roles |
| `08_basic_queries.png` | results of a few queries from `07_basic_queries.sql` | Queries |
| `09_advanced_queries.png` | JOIN / CTE / window function results from `08_advanced_queries.sql` | Queries |
| `10_transaction_two_sessions.png` | two Query Tool tabs: second session waits and then fails | Transactions |
| `11_explain_before.png` | `EXPLAIN ANALYZE` with Seq Scan | Indexing |
| `12_explain_after.png` | `EXPLAIN ANALYZE` with Index/Bitmap Scan | Indexing |
| `18_backup.png` | `backup.ps1` output and files in `backup\dumps` | Backup |
| `19_restore_check.png` | `restore.ps1`: row counts equal | Backup |
| `20_github_repo.png` | the repository with commits | Result |

