-- =====================================================================
-- 07_basic_queries.sql
-- Project : StudyRoom AUCA
-- Labs    : 4 (first query), 10 (structure), 11 (CRUD), 12 (querying),
--           13 (aggregates)
-- Run in  : pgAdmin Query Tool on study_rooms_db. Run query by query
--           (select the text, press F5) and take screenshots.
-- =====================================================================

-- ---------- Lab 4 / 12: SELECT, WHERE, ORDER BY, LIMIT -----------------

-- Q1. All rooms, smallest first
SELECT room_id, room_number, floor, capacity, room_type
FROM   rooms
ORDER  BY capacity, room_number;

-- Q2. Rooms for groups of at least 8 people
SELECT room_number, capacity, room_type
FROM   rooms
WHERE  capacity >= 8
ORDER  BY capacity DESC;

-- Q3. Rooms with capacity between 4 and 10 that are not seminar rooms
SELECT room_number, capacity, room_type
FROM   rooms
WHERE  capacity BETWEEN 4 AND 10
  AND  room_type <> 'seminar';

-- Q4. Rooms of type study or group (IN)
SELECT room_number, room_type, capacity
FROM   rooms
WHERE  room_type IN ('study', 'group');

-- Q5. Search users by name, case-insensitive (ILIKE) and by email (LIKE)
SELECT user_id, full_name, email
FROM   users
WHERE  full_name ILIKE '%dr.%'
   OR  email LIKE 'a%';

-- Q6. Students without a student card number would be a data error (IS NULL)
SELECT full_name, student_id
FROM   users
WHERE  role_id = 1 AND student_id IS NULL;

-- Q7. The next 5 upcoming bookings (LIMIT)
SELECT booking_date, start_time, building_name, room_number, full_name
FROM   v_reservation_details
WHERE  status = 'confirmed' AND booking_date >= CURRENT_DATE
ORDER  BY booking_date, start_time
LIMIT  5;

-- Q8. Distinct room types in use (DISTINCT)
SELECT DISTINCT room_type FROM rooms ORDER BY room_type;

-- ---------- Lab 12: CASE -------------------------------------------------

-- Q9. Label rooms by size
SELECT room_number,
       capacity,
       CASE
           WHEN capacity <= 4  THEN 'small'
           WHEN capacity <= 10 THEN 'medium'
           ELSE 'large'
       END AS size_category
FROM   rooms
ORDER  BY capacity;

-- ---------- Lab 13: aggregates, GROUP BY, HAVING ------------------------

-- Q10. Reservations per status
SELECT status, COUNT(*) AS total
FROM   reservations
GROUP  BY status
ORDER  BY total DESC;

-- Q11. Average, min and max capacity per room type
SELECT room_type,
       COUNT(*)                     AS rooms,
       ROUND(AVG(capacity), 1)      AS avg_capacity,
       MIN(capacity)                AS min_capacity,
       MAX(capacity)                AS max_capacity
FROM   rooms
GROUP  BY room_type
ORDER  BY rooms DESC;

-- Q12. Users with at least 2 reservations (HAVING)
SELECT u.full_name, COUNT(*) AS reservations
FROM   reservations r
JOIN   users u ON u.user_id = r.user_id
GROUP  BY u.full_name
HAVING COUNT(*) >= 2
ORDER  BY reservations DESC, u.full_name;

-- Q13. Total number of people who attended completed sessions
SELECT SUM(attendees) AS total_attendees, COUNT(*) AS sessions
FROM   reservations
WHERE  status = 'completed';

-- ---------- Lab 11: INSERT / UPDATE / DELETE ----------------------------

-- Q14. INSERT: a new equipment type
INSERT INTO amenities (amenity_name) VALUES ('Printer');

-- Q15. UPDATE: the room got a bigger table, capacity grows
UPDATE rooms SET capacity = 5 WHERE room_number = '101';

-- Q16. DELETE: remove the equipment we just added (nothing references it yet)
DELETE FROM amenities WHERE amenity_name = 'Printer';

-- Q17. Foreign keys protect data: this must FAIL (room 1 has reservations)
-- DELETE FROM rooms WHERE room_id = 1;
-- ERROR: update or delete on table "rooms" violates foreign key constraint

-- Restore capacity so later demos match the screenshots
UPDATE rooms SET capacity = 4 WHERE room_number = '101';

-- ---------- Lab 10: viewing structure (information_schema) --------------
-- In psql also run:  \dt   \d reservations   \di   \dv   \df   \du

-- Q18. Columns of the reservations table
SELECT column_name, data_type, is_nullable, column_default
FROM   information_schema.columns
WHERE  table_schema = 'public' AND table_name = 'reservations'
ORDER  BY ordinal_position;

-- Q19. All tables of the project with their column count
SELECT t.table_name, COUNT(c.column_name) AS columns
FROM   information_schema.tables t
JOIN   information_schema.columns c
       ON c.table_schema = t.table_schema AND c.table_name = t.table_name
WHERE  t.table_schema = 'public' AND t.table_type = 'BASE TABLE'
GROUP  BY t.table_name
ORDER  BY t.table_name;

-- Q20. Constraints of the reservations table
SELECT conname AS constraint_name, contype AS type
FROM   pg_constraint
WHERE  conrelid = 'reservations'::regclass
ORDER  BY contype, conname;
