-- =====================================================================
-- 04_import_csv.sql
-- Project : StudyRoom AUCA
-- Lab     : 11 (\copy), 17 (data import/export)
-- Run in  : psql, connected to study_rooms_db, FROM the project folder:
--             cd C:\Users\99655\Documents\Room_reservation_system_Databases
--             psql -U postgres -d study_rooms_db -f sql/04_import_csv.sql
--           (\copy is a psql command, it does not work in pgAdmin Query Tool.
--            In pgAdmin you can do the same with right-click table ->
--            Import/Export Data..., header = on, delimiter = comma.)
-- =====================================================================

\copy users (role_id, full_name, email, student_id) FROM 'data/users.csv' WITH (FORMAT csv, HEADER true)
\copy room_amenities (room_id, amenity_id, quantity) FROM 'data/room_amenities.csv' WITH (FORMAT csv, HEADER true)

-- Quick check
SELECT COUNT(*) AS users_loaded          FROM users;
SELECT COUNT(*) AS room_amenities_loaded FROM room_amenities;
