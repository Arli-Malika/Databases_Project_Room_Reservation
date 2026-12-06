-- =====================================================================
-- 08_advanced_queries.sql
-- Project : StudyRoom AUCA
-- Labs    : 14 (joins), 15 (advanced querying), 12-13 (CTE, EXISTS,
--           window functions)
-- Run in  : pgAdmin Query Tool on study_rooms_db, query by query.
-- =====================================================================

-- A1. INNER JOIN: every confirmed booking with the people and place
SELECT rs.booking_date, ts.start_time, ts.end_time,
       b.building_name, r.room_number, u.full_name, ro.role_name
FROM   reservations rs
JOIN   users u       ON u.user_id     = rs.user_id
JOIN   roles ro      ON ro.role_id    = u.role_id
JOIN   rooms r       ON r.room_id     = rs.room_id
JOIN   buildings b   ON b.building_id = r.building_id
JOIN   time_slots ts ON ts.slot_id    = rs.slot_id
WHERE  rs.status = 'confirmed'
ORDER  BY rs.booking_date, ts.start_time;

-- A2. LEFT JOIN: rooms that were NEVER booked (no matching reservation)
SELECT r.room_number, b.building_name
FROM   rooms r
JOIN   buildings b ON b.building_id = r.building_id
LEFT   JOIN reservations rs ON rs.room_id = r.room_id
WHERE  rs.reservation_id IS NULL;

-- A3. LEFT JOIN + GROUP BY: how many bookings each room has (0 included)
SELECT b.building_name, r.room_number,
       COUNT(rs.reservation_id) AS bookings
FROM   rooms r
JOIN   buildings b ON b.building_id = r.building_id
LEFT   JOIN reservations rs ON rs.room_id = r.room_id
                           AND rs.status <> 'cancelled'
GROUP  BY b.building_name, r.room_number
ORDER  BY bookings DESC, b.building_name, r.room_number;

-- A4. Many-to-many: rooms with their equipment as one text line
SELECT r.room_number,
       STRING_AGG(a.amenity_name || ' x' || ra.quantity, ', '
                  ORDER BY a.amenity_name) AS equipment
FROM   rooms r
JOIN   room_amenities ra ON ra.room_id    = r.room_id
JOIN   amenities a       ON a.amenity_id  = ra.amenity_id
GROUP  BY r.room_number
ORDER  BY r.room_number;

-- A5. EXISTS: users who made at least one booking
SELECT u.full_name
FROM   users u
WHERE  EXISTS (SELECT 1 FROM reservations r WHERE r.user_id = u.user_id)
ORDER  BY u.full_name;

-- A6. NOT EXISTS: active users who never booked anything
SELECT u.full_name, u.email
FROM   users u
WHERE  u.is_active
  AND  NOT EXISTS (SELECT 1 FROM reservations r WHERE r.user_id = u.user_id);

-- A7. Subquery: bookings in rooms bigger than the average room
SELECT r.room_number, r.capacity, COUNT(*) AS bookings
FROM   reservations rs
JOIN   rooms r ON r.room_id = rs.room_id
WHERE  r.capacity > (SELECT AVG(capacity) FROM rooms)
GROUP  BY r.room_number, r.capacity
ORDER  BY bookings DESC;

-- A8. CTE: room utilisation, share of seats that were actually used
WITH room_usage AS (
    SELECT room_id,
           COUNT(*)       AS sessions,
           AVG(attendees) AS avg_attendees
    FROM   reservations
    WHERE  status IN ('completed', 'confirmed')
    GROUP  BY room_id
)
SELECT r.room_number, r.capacity, ru.sessions,
       ROUND(ru.avg_attendees, 1)                       AS avg_attendees,
       ROUND(100 * ru.avg_attendees / r.capacity, 0)    AS fill_percent
FROM   room_usage ru
JOIN   rooms r ON r.room_id = ru.room_id
ORDER  BY fill_percent DESC;

-- A9. Window function RANK: most active users
SELECT full_name, bookings,
       RANK() OVER (ORDER BY bookings DESC) AS activity_rank
FROM  (SELECT u.full_name, COUNT(*) AS bookings
       FROM   reservations r
       JOIN   users u ON u.user_id = r.user_id
       WHERE  r.status <> 'cancelled'
       GROUP  BY u.full_name) t
ORDER  BY activity_rank, full_name;

-- A10. Window function: running total of bookings per day
SELECT booking_date,
       COUNT(*)                                  AS bookings_that_day,
       SUM(COUNT(*)) OVER (ORDER BY booking_date) AS running_total
FROM   reservations
WHERE  status <> 'cancelled'
GROUP  BY booking_date
ORDER  BY booking_date;

-- A11. Window function PARTITION BY + LAG: gap between a user's bookings
SELECT u.full_name, rs.booking_date,
       LAG(rs.booking_date) OVER (PARTITION BY rs.user_id
                                  ORDER BY rs.booking_date) AS previous_booking,
       rs.booking_date
         - LAG(rs.booking_date) OVER (PARTITION BY rs.user_id
                                      ORDER BY rs.booking_date) AS days_between
FROM   reservations rs
JOIN   users u ON u.user_id = rs.user_id
WHERE  rs.status <> 'cancelled'
ORDER  BY u.full_name, rs.booking_date;

-- A12. Peak time slots: which slot is the most popular (GROUP BY + HAVING)
SELECT ts.start_time, ts.end_time, COUNT(*) AS bookings
FROM   reservations rs
JOIN   time_slots ts ON ts.slot_id = rs.slot_id
WHERE  rs.status <> 'cancelled'
GROUP  BY ts.start_time, ts.end_time
HAVING COUNT(*) >= 2
ORDER  BY bookings DESC, ts.start_time;

-- A13. Free slots matrix: all slots x rooms for tomorrow with CROSS JOIN
SELECT r.room_number, ts.start_time,
       CASE WHEN EXISTS (SELECT 1 FROM reservations x
                         WHERE x.room_id = r.room_id
                           AND x.slot_id = ts.slot_id
                           AND x.booking_date = CURRENT_DATE + 1
                           AND x.status = 'confirmed')
            THEN 'booked' ELSE 'free' END AS state
FROM   rooms r
CROSS  JOIN time_slots ts
ORDER  BY r.room_number, ts.start_time;

-- A14. Our own function: rooms free tomorrow at slot 1 for 4+ people,
--      for student user 4
SELECT * FROM get_free_rooms(CURRENT_DATE + 1, 1, 4, 4);

-- A15. UNION: everybody who may be contacted (users) and their role label
SELECT full_name AS name, 'user'  AS kind FROM users WHERE role_id = 2
UNION
SELECT building_name, 'building' FROM buildings
ORDER  BY kind, name;

-- A16. Audit trail: the life of each booking from reservation_log
SELECT l.changed_at, l.action, l.old_status, l.new_status,
       d.full_name, d.room_number
FROM   reservation_log l
JOIN   v_reservation_details d ON d.reservation_id = l.reservation_id
WHERE  l.action <> 'created'
ORDER  BY l.changed_at;
