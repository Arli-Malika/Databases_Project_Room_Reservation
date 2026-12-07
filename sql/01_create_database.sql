
-- 01_create_database.sql
-- Project : University Study Room Reservation System
-- Lab     : 5 (Databases)
-- Run in  : pgAdmin Query Tool, connected to the default "postgres" DB.

DROP DATABASE IF EXISTS study_rooms_db;

CREATE DATABASE study_rooms_db
    ENCODING 'UTF8'
    TEMPLATE template0;

COMMENT ON DATABASE study_rooms_db IS
    'StudyRoom AUCA: university study room reservation system (final project)';

