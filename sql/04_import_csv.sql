
-- 04_import_csv.sql
-- Lab     : 11, 17 

\copy users (role_id, full_name, email, student_id) FROM 'data/users.csv' WITH (FORMAT csv, HEADER true)
\copy room_amenities (room_id, amenity_id, quantity) FROM 'data/room_amenities.csv' WITH (FORMAT csv, HEADER true)

-- check
SELECT COUNT(*) AS users_loaded          FROM users;
SELECT COUNT(*) AS room_amenities_loaded FROM room_amenities;
