# Backup and recovery strategy (lab 17)

## What is protected

- the data of `study_rooms_db` (users, rooms, bookings, audit log);
- the database roles `app_user` and `report_reader` (stored at cluster level, not in the database dump).

## Backup types

| Type | Command | Purpose |
| --- | --- | --- |
| Custom-format dump | `pg_dump -Fc` | main backup, compressed, restorable by `pg_restore` (can restore a single table) |
| Plain SQL dump | `pg_dump` | readable, can be opened and reviewed in an editor |
| Roles | `pg_dumpall --globals-only` | roles and their privileges (contains password hashes: keep local) |
| CSV export | `\copy (...) TO ... CSV HEADER` | reports for people (Excel) |

`backup\backup.ps1` creates all four with a timestamp in the file name.

## Schedule (proposal for a real deployment)

| When | What | Keep |
| --- | --- | --- |
| Every night | `pg_dump -Fc` | 14 days |
| Before any schema change | manual dump | until the change is verified |
| Weekly | `pg_dumpall --globals-only` | 4 weeks |
| Monthly | copy of the dump to another disk or cloud | 6 months |

## Recovery procedure

1. Create an empty database (never overwrite the damaged one first).
2. `pg_restore -d <new_db> --no-owner --no-privileges <dump>`.
3. Recreate roles from `globals_*.sql` if the whole server was lost, then set passwords again.
4. Verify: compare row counts of `users`, `rooms`, `reservations`, `reservation_log` with the original or with the last known numbers.
5. Switch the application to the restored database.

`backup\restore.ps1` automates steps 1, 2 and 4 and prints both counts side by side.

## Disaster examples

| Case | Recovery |
| --- | --- |
| Someone ran `DELETE FROM reservations` | restore the last dump into a new database, copy the rows back |
| Disk failure | new server, roles from `globals`, data from the last dump |
| Bad schema change | restore the dump taken before the change |

## Security rules

Dumps never go to GitHub (`.gitignore` excludes `backup/dumps/`, `*.dump`, `*.backup`, `globals_*.sql`).
Passwords are typed when prompted and are never written in scripts.

## Limits of this strategy

A nightly dump can lose up to one day of data. For a smaller loss window, enable WAL archiving
(point-in-time recovery); this is described but not implemented in the project.
