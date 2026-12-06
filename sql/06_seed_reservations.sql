-- =====================================================================
-- 06_seed_reservations.sql
-- Project : StudyRoom AUCA
-- Lab     : 11 (INSERT, UPDATE)
-- Run in  : pgAdmin Query Tool on study_rooms_db, after 05_...sql
-- Sample bookings use dates relative to today (CURRENT_DATE), so the demo
-- data is always "recent" whenever the script is run.
-- Future bookings go through the trigger: every rule is checked.
-- Past bookings are inserted directly as 'completed' (history).
-- =====================================================================

-- History: completed bookings in the past two weeks
INSERT INTO reservations (user_id, room_id, slot_id, booking_date, attendees, purpose, status)
VALUES
    (4,  1, 1, CURRENT_DATE - 12, 3, 'Calculus group study',    'completed'),
    (5,  2, 2, CURRENT_DATE - 11, 5, 'Databases project',       'completed'),
    (6,  3, 3, CURRENT_DATE - 10, 8, 'Hackathon planning',      'completed'),
    (7,  4, 4, CURRENT_DATE - 9,  15,'Python workshop',         'completed'),
    (2,  5, 2, CURRENT_DATE - 8,  30,'Guest lecture',           'completed'),
    (8,  1, 5, CURRENT_DATE - 7,  4, 'Exam revision',           'completed'),
    (9,  7, 3, CURRENT_DATE - 6,  3, 'Reading session',         'completed'),
    (10, 8, 6, CURRENT_DATE - 5,  7, 'Student club meeting',    'completed'),
    (4,  2, 1, CURRENT_DATE - 4,  6, 'Algorithms practice',     'completed'),
    (11, 3, 2, CURRENT_DATE - 3,  9, 'Team presentation rehearsal', 'completed'),
    (5,  1, 3, CURRENT_DATE - 2,  4, 'Linear algebra',          'completed'),
    (12, 7, 4, CURRENT_DATE - 1,  2, 'Thesis discussion',       'completed');

-- A cancelled booking in the past (shows the audit log and that cancelled
-- bookings do not block a slot)
INSERT INTO reservations (user_id, room_id, slot_id, booking_date, attendees, purpose, status)
VALUES (6, 1, 2, CURRENT_DATE - 6, 4, 'Cancelled study session', 'cancelled');

-- Upcoming confirmed bookings (validated by the trigger)
SELECT book_room(4,  1, 1, CURRENT_DATE + 1, 4, 'Midterm preparation');
SELECT book_room(5,  2, 2, CURRENT_DATE + 1, 5, 'Databases final project');
SELECT book_room(6,  3, 3, CURRENT_DATE + 2, 8, 'Group assignment');
SELECT book_room(2,  5, 2, CURRENT_DATE + 2, 35,'Seminar: query optimization');
SELECT book_room(3,  4, 4, CURRENT_DATE + 3, 18,'Lab session');
SELECT book_room(7,  7, 5, CURRENT_DATE + 3, 3, 'Quiet reading');
SELECT book_room(1,  6, 6, CURRENT_DATE + 4, 10,'Staff meeting');
SELECT book_room(8,  8, 3, CURRENT_DATE + 4, 6, 'Club meeting');
SELECT book_room(9,  1, 7, CURRENT_DATE + 5, 2, 'Pair programming');
SELECT book_room(10, 2, 1, CURRENT_DATE + 5, 6, 'English debate practice');

-- Cancel one upcoming booking: the trigger writes it into reservation_log
SELECT cancel_reservation(
    (SELECT reservation_id FROM reservations WHERE purpose = 'Pair programming'),
    9);

SELECT status, COUNT(*) AS reservations FROM reservations GROUP BY status ORDER BY status;
