-- =====================================================================
-- 03_seed.sql
-- Project : StudyRoom AUCA
-- Lab     : 11 (basic data operations: INSERT)
-- Run in  : pgAdmin Query Tool on study_rooms_db, after 02_schema.sql
-- Loads reference data and rooms. Users and room_amenities come from CSV
-- files in 04_import_csv.sql. Reservations come after the triggers
-- (06_seed_reservations.sql) so that every booking is checked by the rules.
-- NOTE: role ids below rely on a freshly created schema (1 = student, ...).
-- =====================================================================

INSERT INTO roles (role_name, role_level, max_weekly_bookings, max_days_ahead)
VALUES
    ('student', 1,  3,  7),
    ('faculty', 2,  6, 14),
    ('admin',   3, 20, 30);

INSERT INTO buildings (building_name, opens_at, closes_at)
VALUES
    ('Main Building', '08:00', '19:00'),
    ('Library',       '08:00', '20:00');

INSERT INTO amenities (amenity_name)
VALUES
    ('Projector'),
    ('Whiteboard'),
    ('Computers'),
    ('Video conferencing');

-- Seven 80-minute slots with 15-minute breaks, like university lessons
INSERT INTO time_slots (start_time, end_time)
VALUES
    ('08:00', '09:20'),
    ('09:35', '10:55'),
    ('11:10', '12:30'),
    ('12:45', '14:05'),
    ('14:20', '15:40'),
    ('15:55', '17:15'),
    ('17:30', '18:50');

-- Rooms: building_id, min_role_id, room_number, floor, capacity, room_type
INSERT INTO rooms (building_id, min_role_id, room_number, floor, capacity, room_type)
VALUES
    (1, 1, '101', 1,  4, 'study'),
    (1, 1, '102', 1,  6, 'study'),
    (1, 1, '201', 2, 10, 'group'),
    (1, 1, '202', 2, 20, 'computer'),
    (1, 2, '301', 3, 40, 'seminar'),   -- faculty and admin only
    (1, 3, '401', 4, 12, 'seminar'),   -- admin only (board room)
    (2, 1, 'L1',  1,  4, 'study'),
    (2, 1, 'L2',  1,  8, 'group'),
    (2, 1, 'L3',  2,  2, 'study');   -- never booked in the sample data

-- Quick check
SELECT 'roles' AS table_name, COUNT(*) AS rows FROM roles
UNION ALL SELECT 'buildings', COUNT(*) FROM buildings
UNION ALL SELECT 'amenities', COUNT(*) FROM amenities
UNION ALL SELECT 'time_slots', COUNT(*) FROM time_slots
UNION ALL SELECT 'rooms', COUNT(*) FROM rooms;
