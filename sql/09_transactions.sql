-- =====================================================================
-- 09_transactions.sql
-- Project : StudyRoom AUCA
-- Lab     : 16 (transactions, ACID, isolation levels, SAVEPOINT)
-- Run in  : pgAdmin Query Tool on study_rooms_db. Run each numbered block
--           separately (select the block, F5). Blocks 4 and 5 need TWO
--           Query Tool tabs (two sessions): open a second tab with the
--           "Query Tool" toolbar button on the same database.
-- Tip     : in pgAdmin keep the default auto-commit on; BEGIN ... COMMIT
--           still works as an explicit transaction.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. ATOMICITY: all or nothing (COMMIT)
--    Book two consecutive slots for a project work: both rows or none.
-- ---------------------------------------------------------------------
BEGIN;
    SELECT book_room(5, 3, 4, CURRENT_DATE + 3, 6, 'Two-slot workshop, part 1');
    SELECT book_room(5, 3, 5, CURRENT_DATE + 3, 6, 'Two-slot workshop, part 2');
COMMIT;

SELECT reservation_id, slot_id, purpose FROM reservations
WHERE  purpose LIKE 'Two-slot workshop%' ORDER BY slot_id;

-- ---------------------------------------------------------------------
-- 2. ATOMICITY: ROLLBACK when the second step breaks a rule
--    Part 2 asks for 99 people: the trigger fails, so we ROLLBACK
--    and part 1 disappears too.
-- ---------------------------------------------------------------------
BEGIN;
    SELECT book_room(6, 4, 1, CURRENT_DATE + 2, 10, 'Big event, part 1');
    SELECT book_room(6, 4, 2, CURRENT_DATE + 2, 99, 'Big event, part 2');  -- ERROR
ROLLBACK;

SELECT COUNT(*) AS should_be_zero
FROM   reservations WHERE purpose LIKE 'Big event%';

-- ---------------------------------------------------------------------
-- 3. SAVEPOINT: undo only a part of a transaction
--    A student tries room 301 (faculty only), fails, and falls back to 202.
-- ---------------------------------------------------------------------
BEGIN;
    SELECT book_room(7, 1, 6, CURRENT_DATE + 1, 3, 'Study group');   -- ok

    SAVEPOINT try_seminar_room;
    SELECT book_room(7, 5, 3, CURRENT_DATE + 1, 3, 'Seminar room?'); -- ERROR: role
    ROLLBACK TO SAVEPOINT try_seminar_room;

    SELECT book_room(7, 4, 3, CURRENT_DATE + 1, 3, 'Computer room instead');
COMMIT;

SELECT reservation_id, room_id, slot_id, purpose
FROM   reservations
WHERE  user_id = 7 AND booking_date = CURRENT_DATE + 1;

-- ---------------------------------------------------------------------
-- 4. ISOLATION / CONSISTENCY: two users fight for the same slot
--    Needs TWO Query Tool tabs. Run the steps in the order A1, B1, A2, B2.
--
--    SESSION A (tab 1)                       SESSION B (tab 2)
--    A1: BEGIN;
--        SELECT book_room(8, 2, 4,
--           CURRENT_DATE + 4, 4, 'A wins');
--                                            B1: BEGIN;
--                                                SELECT book_room(9, 2, 4,
--                                                   CURRENT_DATE + 4, 4, 'B waits');
--                                                -- B WAITS: A holds the slot
--    A2: COMMIT;
--                                            B2: -- B now fails with:
--                                                -- duplicate key value violates
--                                                -- unique constraint
--                                                -- "uq_room_date_slot_active"
--                                                ROLLBACK;
--
--    Result: exactly one booking exists. No double booking is possible,
--    even when two sessions act at the same moment (Isolation + Consistency).
-- ---------------------------------------------------------------------

-- ---------------------------------------------------------------------
-- 5. ISOLATION LEVELS: READ COMMITTED (default) vs REPEATABLE READ
--    Needs TWO tabs.
--
--    SESSION A                                SESSION B
--    BEGIN ISOLATION LEVEL REPEATABLE READ;
--    SELECT COUNT(*) FROM reservations
--    WHERE status = 'confirmed';   -- say 14
--                                             SELECT book_room(10, 8, 2,
--                                                CURRENT_DATE + 3, 3, 'Late booking');
--    SELECT COUNT(*) FROM reservations
--    WHERE status = 'confirmed';   -- still 14 (snapshot)
--    COMMIT;
--    SELECT COUNT(*) FROM reservations
--    WHERE status = 'confirmed';   -- now 15
--
--    With the default READ COMMITTED the second SELECT in session A
--    would already show 15.
-- ---------------------------------------------------------------------

-- ---------------------------------------------------------------------
-- 6. Show the current isolation level and the transaction id
-- ---------------------------------------------------------------------
SHOW transaction_isolation;

BEGIN;
    SELECT txid_current() AS my_transaction_id;
ROLLBACK;

-- ---------------------------------------------------------------------
-- 7. DURABILITY: after COMMIT the data survives a restart or a restore
--    (this is what the backup/restore demo in docs/backup_strategy.md and
--    backup/ proves: the restored database contains the same bookings).
-- ---------------------------------------------------------------------
