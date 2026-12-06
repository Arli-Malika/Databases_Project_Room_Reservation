-- =====================================================================
-- 10_indexing.sql
-- Project : StudyRoom AUCA
-- Lab     : 14 (indexes), 10 (viewing indexes)
-- Run in  : pgAdmin Query Tool on study_rooms_db, block by block.
-- The real tables are small, so the demo uses a copy-like table filled with
-- 300 000 generated rows. It is dropped at the end.
-- =====================================================================

-- 1. Demo table with the same shape as reservations
DROP TABLE IF EXISTS reservations_bench;

CREATE TABLE reservations_bench AS
SELECT  g                                  AS reservation_id,
        1 + (g % 13)                       AS user_id,
        1 + (g % 9)                        AS room_id,
        1 + (g % 7)                        AS slot_id,
        DATE '2025-01-01' + (g % 700)      AS booking_date,
        'confirmed'::VARCHAR(10)           AS status
FROM    generate_series(1, 300000) AS g;

ANALYZE reservations_bench;

-- 2. BEFORE: no index on booking_date -> Sequential Scan
EXPLAIN ANALYZE
SELECT * FROM reservations_bench WHERE booking_date = DATE '2026-03-15';

-- 3. Create an index (B-tree) on the searched column
CREATE INDEX idx_bench_booking_date ON reservations_bench (booking_date);
ANALYZE reservations_bench;

-- 4. AFTER: Index / Bitmap Scan, much faster
EXPLAIN ANALYZE
SELECT * FROM reservations_bench WHERE booking_date = DATE '2026-03-15';

-- 5. Composite index for the typical "is this room free?" lookup
EXPLAIN ANALYZE
SELECT * FROM reservations_bench
WHERE  room_id = 3 AND booking_date = DATE '2026-03-15' AND slot_id = 2;

CREATE INDEX idx_bench_room_date_slot
    ON reservations_bench (room_id, booking_date, slot_id);
ANALYZE reservations_bench;

EXPLAIN ANALYZE
SELECT * FROM reservations_bench
WHERE  room_id = 3 AND booking_date = DATE '2026-03-15' AND slot_id = 2;

-- 6. Indexes of the REAL table (lab 10): list them
SELECT indexname, indexdef
FROM   pg_indexes
WHERE  tablename = 'reservations'
ORDER  BY indexname;
-- The partial unique indexes uq_room_date_slot_active and
-- uq_user_date_slot_active serve two purposes at once: they enforce the
-- time slot rule AND they speed up the "is the room free" lookup.

-- 7. Indexes for the foreign keys and search columns we use most
--    (PostgreSQL does not create indexes on foreign keys automatically)
CREATE INDEX IF NOT EXISTS idx_reservations_user_id
    ON reservations (user_id);
CREATE INDEX IF NOT EXISTS idx_reservations_booking_date
    ON reservations (booking_date);
CREATE INDEX IF NOT EXISTS idx_rooms_building_id
    ON rooms (building_id);
CREATE INDEX IF NOT EXISTS idx_users_role_id
    ON users (role_id);

-- 8. Size of the indexes versus the table (indexes cost disk space)
SELECT pg_size_pretty(pg_relation_size('reservations_bench'))        AS table_size,
       pg_size_pretty(pg_indexes_size('reservations_bench'))         AS indexes_size;

-- 9. Clean up the demo table
DROP TABLE reservations_bench;
