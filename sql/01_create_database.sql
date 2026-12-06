-- =====================================================================
-- 01_create_database.sql
-- Project : StudyRoom AUCA - University Study Room Reservation System
-- Lab     : 5 (Databases)
-- Run in  : pgAdmin Query Tool, connected to the default "postgres" DB
--           (CREATE DATABASE cannot run inside a transaction block).
-- =====================================================================

-- Start from a clean state (safe to re-run during development)
DROP DATABASE IF EXISTS study_rooms_db;

CREATE DATABASE study_rooms_db
    ENCODING 'UTF8'
    TEMPLATE template0;

COMMENT ON DATABASE study_rooms_db IS
    'StudyRoom AUCA: university study room reservation system (final project)';

-- After this script: in pgAdmin right-click Databases -> Refresh,
-- then open a Query Tool on study_rooms_db to run 02_schema.sql.
