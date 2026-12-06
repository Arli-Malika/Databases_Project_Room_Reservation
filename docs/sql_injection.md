# SQL injection: attack and protection

## Where it is demonstrated

The page **SQL injection demo** of the web app (`app/app.py`, functions `search_vulnerable` and `search_safe`).
The same input is sent to two versions of one search ("find my bookings by purpose").

## The vulnerable code

```python
sql = ("SELECT reservation_id, full_name, purpose, status FROM v_reservation_details "
       f"WHERE user_id = {user_id} AND purpose ILIKE '%{text}%'")
```

User text becomes part of the SQL command. The version is active only when the app is started with `DEMO_VULNERABLE=1`.

## Attack 1: bypass the filter (data of other users)

Input: `zzz' OR 1=1 --`

Resulting SQL: `... AND purpose ILIKE '%zzz' OR 1=1 --%'`.
`OR 1=1` is always true and `--` comments out the rest, so every booking of every user is returned.

## Attack 2: steal other tables (UNION)

Input: `zzz' UNION SELECT user_id, email, student_id, 'x' FROM users --`

If the application connects as a powerful role (for example `postgres`), the e-mails and student numbers of all users appear in the result table.

## Protection (defence in depth)

| Layer | What it does |
| --- | --- |
| 1. Parameterised queries | `WHERE purpose ILIKE %s` with the value passed separately. The database treats the text as data, never as SQL. The safe column of the demo returns 0 rows for both attacks. |
| 2. Least privilege (`sql/11_security_roles.sql`) | The app connects as `app_user`, which has no right to read `users.email` or `users.student_id`, and cannot `DELETE` bookings or `DROP` tables. Attack 2 fails with `permission denied` even in the vulnerable code. |
| 3. Business rules in the database | Triggers and constraints reject invalid data no matter who sends it. |
| 4. No secrets in the repository | Passwords come from environment variables. |

## How to reproduce (see README for the exact commands)

1. Start the app as `postgres` with `DEMO_VULNERABLE=1`: both attacks succeed on the vulnerable side.
2. Start it as `app_user`: attack 1 still shows the bookings (the first layer is missing in the vulnerable code), attack 2 is blocked by privileges.
3. The safe side blocks both attacks in every case.
