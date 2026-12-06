-- =====================================================================
-- 11_security_roles.sql
-- Project : StudyRoom AUCA
-- Labs    : 3 (\du), 17 (roles are saved by pg_dumpall --globals-only)
-- Purpose : least privilege. The web app must NOT connect as "postgres".
--           It connects as app_user, which can do only what the app needs.
--           This is also the second line of defence against SQL injection
--           (see docs/sql_injection.md).
-- Run in  : pgAdmin Query Tool on study_rooms_db, as postgres.
-- NO PASSWORDS ARE STORED IN THIS REPOSITORY. After running the script,
-- set the passwords yourself, once, in pgAdmin (do not commit them):
--     ALTER ROLE app_user      PASSWORD 'choose-your-own-password';
--     ALTER ROLE report_reader PASSWORD 'choose-another-password';
-- =====================================================================

-- Re-run safety: remove old roles together with their privileges
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_user') THEN
        DROP OWNED BY app_user;
        DROP ROLE app_user;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'report_reader') THEN
        DROP OWNED BY report_reader;
        DROP ROLE report_reader;
    END IF;
END
$$;

-- ---------------------------------------------------------------------
-- app_user: used by the Flask application
-- ---------------------------------------------------------------------
CREATE ROLE app_user LOGIN;

GRANT CONNECT ON DATABASE study_rooms_db TO app_user;
GRANT USAGE   ON SCHEMA public TO app_user;

-- Read-only reference data
GRANT SELECT ON roles, buildings, rooms, amenities, room_amenities, time_slots
    TO app_user;

-- Users: only the columns the app needs. The email and student_id columns
-- stay hidden, so a stolen app_user connection cannot read them.
GRANT SELECT (user_id, role_id, full_name, is_active) ON users TO app_user;

-- Reservations: create and change them, never delete them
GRANT SELECT, INSERT, UPDATE ON reservations    TO app_user;
GRANT SELECT, INSERT         ON reservation_log TO app_user;
GRANT USAGE ON SEQUENCE reservations_reservation_id_seq,
                        reservation_log_log_id_seq
    TO app_user;

-- Views and functions of the project
GRANT SELECT  ON v_reservation_details TO app_user;
GRANT EXECUTE ON FUNCTION get_free_rooms(DATE, INTEGER, INTEGER, INTEGER),
                          book_room(INTEGER, INTEGER, INTEGER, DATE, INTEGER, VARCHAR),
                          cancel_reservation(INTEGER, INTEGER),
                          complete_past_reservations()
    TO app_user;

-- ---------------------------------------------------------------------
-- report_reader: read-only access for reports and the admin dashboard
-- ---------------------------------------------------------------------
CREATE ROLE report_reader LOGIN;

GRANT CONNECT ON DATABASE study_rooms_db TO report_reader;
GRANT USAGE   ON SCHEMA public TO report_reader;
GRANT SELECT  ON ALL TABLES IN SCHEMA public TO report_reader;

-- ---------------------------------------------------------------------
-- Check (lab 3: \du in psql shows the roles too)
-- ---------------------------------------------------------------------
SELECT rolname, rolcanlogin, rolsuper
FROM   pg_roles
WHERE  rolname IN ('app_user', 'report_reader', 'postgres');
