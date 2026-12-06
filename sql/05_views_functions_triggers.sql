-- =====================================================================
-- 05_views_functions_triggers.sql
-- Project : StudyRoom AUCA
-- Labs    : 12-15 (views, functions, subqueries, CASE, EXISTS)
-- Run in  : pgAdmin Query Tool on study_rooms_db, after 02-04
-- Business rules live in the database, so every client (the web app, psql,
-- pgAdmin) is protected by the same checks.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. TRIGGER: check_reservation_rules
--    Runs before a reservation becomes 'confirmed' and enforces:
--      - the user is active
--      - ROOM CAPACITY:  attendees <= rooms.capacity
--      - USER ROLES:     role_level >= room's minimum role level
--      - date is not in the past and not further ahead than the role allows
--      - TIME SLOT LOGIC: the slot fits the building's opening hours
--      - the role's weekly booking limit
--    (a double booking of the same room/date/slot is stopped separately by
--     the partial unique index uq_room_date_slot_active)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION check_reservation_rules()
RETURNS TRIGGER AS $$
DECLARE
    v_capacity     INTEGER;
    v_room_active  BOOLEAN;
    v_min_level    INTEGER;
    v_user_level   INTEGER;
    v_max_weekly   INTEGER;
    v_max_ahead    INTEGER;
    v_user_active  BOOLEAN;
    v_opens        TIME;
    v_closes       TIME;
    v_slot_start   TIME;
    v_slot_end     TIME;
    v_week_count   INTEGER;
BEGIN
    -- Only confirmed bookings are checked. Cancelling or completing a
    -- booking must always be possible.
    IF NEW.status <> 'confirmed' THEN
        RETURN NEW;
    END IF;

    -- On UPDATE, re-check only if something relevant changed
    IF TG_OP = 'UPDATE'
       AND OLD.status = 'confirmed'
       AND OLD.user_id = NEW.user_id
       AND OLD.room_id = NEW.room_id
       AND OLD.slot_id = NEW.slot_id
       AND OLD.booking_date = NEW.booking_date
       AND OLD.attendees = NEW.attendees THEN
        RETURN NEW;
    END IF;

    SELECT r.capacity, r.is_active, mr.role_level, b.opens_at, b.closes_at
      INTO v_capacity, v_room_active, v_min_level, v_opens, v_closes
      FROM rooms r
      JOIN roles mr     ON mr.role_id = r.min_role_id
      JOIN buildings b  ON b.building_id = r.building_id
     WHERE r.room_id = NEW.room_id;

    SELECT u.is_active, ro.role_level, ro.max_weekly_bookings, ro.max_days_ahead
      INTO v_user_active, v_user_level, v_max_weekly, v_max_ahead
      FROM users u
      JOIN roles ro ON ro.role_id = u.role_id
     WHERE u.user_id = NEW.user_id;

    SELECT start_time, end_time
      INTO v_slot_start, v_slot_end
      FROM time_slots
     WHERE slot_id = NEW.slot_id;

    IF NOT v_user_active THEN
        RAISE EXCEPTION 'User % is not active', NEW.user_id
            USING ERRCODE = 'check_violation';
    END IF;

    IF NOT v_room_active THEN
        RAISE EXCEPTION 'Room % is closed for booking', NEW.room_id
            USING ERRCODE = 'check_violation';
    END IF;

    -- ROOM CAPACITY
    IF NEW.attendees > v_capacity THEN
        RAISE EXCEPTION 'Capacity exceeded: % attendees, but the room holds only %',
            NEW.attendees, v_capacity
            USING ERRCODE = 'check_violation';
    END IF;

    -- USER ROLES: access level
    IF v_user_level < v_min_level THEN
        RAISE EXCEPTION 'Your role is not allowed to book this room'
            USING ERRCODE = 'insufficient_privilege';
    END IF;

    -- Booking window
    IF NEW.booking_date < CURRENT_DATE THEN
        RAISE EXCEPTION 'Cannot book a date in the past (%)', NEW.booking_date
            USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.booking_date > CURRENT_DATE + v_max_ahead THEN
        RAISE EXCEPTION 'Your role can book at most % days ahead', v_max_ahead
            USING ERRCODE = 'check_violation';
    END IF;

    -- TIME SLOT LOGIC: the slot must be inside the building's working hours
    IF v_slot_start < v_opens OR v_slot_end > v_closes THEN
        RAISE EXCEPTION 'Slot %-% is outside building hours %-%',
            v_slot_start, v_slot_end, v_opens, v_closes
            USING ERRCODE = 'check_violation';
    END IF;

    -- USER ROLES: weekly limit (confirmed bookings in the same week)
    SELECT COUNT(*)
      INTO v_week_count
      FROM reservations
     WHERE user_id = NEW.user_id
       AND status = 'confirmed'
       AND reservation_id <> COALESCE(NEW.reservation_id, -1)
       AND date_trunc('week', booking_date::timestamp)
           = date_trunc('week', NEW.booking_date::timestamp);

    IF v_week_count >= v_max_weekly THEN
        RAISE EXCEPTION 'Weekly limit reached: your role allows % bookings per week',
            v_max_weekly
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_check_reservation_rules ON reservations;
CREATE TRIGGER trg_check_reservation_rules
    BEFORE INSERT OR UPDATE ON reservations
    FOR EACH ROW
    EXECUTE FUNCTION check_reservation_rules();

-- ---------------------------------------------------------------------
-- 2. TRIGGER: log_reservation_change  (audit trail)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION log_reservation_change()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO reservation_log (reservation_id, action, old_status, new_status)
        VALUES (NEW.reservation_id, 'created', NULL, NEW.status);
    ELSIF OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO reservation_log (reservation_id, action, old_status, new_status)
        VALUES (NEW.reservation_id, NEW.status, OLD.status, NEW.status);
    END IF;
    RETURN NULL;   -- AFTER trigger: return value is ignored
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_log_reservation_change ON reservations;
CREATE TRIGGER trg_log_reservation_change
    AFTER INSERT OR UPDATE ON reservations
    FOR EACH ROW
    EXECUTE FUNCTION log_reservation_change();

-- ---------------------------------------------------------------------
-- 3. VIEW: v_reservation_details  (joins 5 tables, used by the app)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_reservation_details AS
SELECT  rs.reservation_id,
        rs.booking_date,
        ts.start_time,
        ts.end_time,
        b.building_name,
        r.room_number,
        r.capacity,
        rs.attendees,
        u.user_id,
        u.full_name,
        ro.role_name,
        rs.purpose,
        rs.status
FROM    reservations rs
JOIN    users u       ON u.user_id     = rs.user_id
JOIN    roles ro      ON ro.role_id    = u.role_id
JOIN    rooms r       ON r.room_id     = rs.room_id
JOIN    buildings b   ON b.building_id = r.building_id
JOIN    time_slots ts ON ts.slot_id    = rs.slot_id;

-- ---------------------------------------------------------------------
-- 4. FUNCTION: get_free_rooms(date, slot, min capacity, user)
--    Rooms free on a date+slot that hold enough people. If a user is given,
--    only rooms that user's role may book are returned.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION get_free_rooms(
    p_date         DATE,
    p_slot_id      INTEGER,
    p_min_capacity INTEGER DEFAULT 1,
    p_user_id      INTEGER DEFAULT NULL
)
RETURNS TABLE (
    room_id       INTEGER,
    building_name VARCHAR,
    room_number   VARCHAR,
    room_type     VARCHAR,
    capacity      INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT r.room_id, b.building_name, r.room_number, r.room_type, r.capacity
    FROM   rooms r
    JOIN   buildings b ON b.building_id = r.building_id
    JOIN   roles mr    ON mr.role_id    = r.min_role_id
    JOIN   time_slots ts ON ts.slot_id  = p_slot_id
    WHERE  r.is_active
      AND  r.capacity >= p_min_capacity
      AND  ts.start_time >= b.opens_at
      AND  ts.end_time   <= b.closes_at
      AND  NOT EXISTS (                       -- nobody holds this room now
               SELECT 1
               FROM   reservations x
               WHERE  x.room_id      = r.room_id
                 AND  x.booking_date = p_date
                 AND  x.slot_id      = p_slot_id
                 AND  x.status       = 'confirmed')
      AND  (p_user_id IS NULL
            OR mr.role_level <= (SELECT ro.role_level
                                 FROM users u
                                 JOIN roles ro ON ro.role_id = u.role_id
                                 WHERE u.user_id = p_user_id))
    ORDER  BY r.capacity, b.building_name, r.room_number;
END;
$$ LANGUAGE plpgsql STABLE;

-- ---------------------------------------------------------------------
-- 5. FUNCTION: book_room  (used by the app; the trigger checks all rules)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION book_room(
    p_user_id   INTEGER,
    p_room_id   INTEGER,
    p_slot_id   INTEGER,
    p_date      DATE,
    p_attendees INTEGER,
    p_purpose   VARCHAR DEFAULT NULL
)
RETURNS INTEGER AS $$
DECLARE
    v_id INTEGER;
BEGIN
    INSERT INTO reservations (user_id, room_id, slot_id, booking_date, attendees, purpose)
    VALUES (p_user_id, p_room_id, p_slot_id, p_date, p_attendees, p_purpose)
    RETURNING reservation_id INTO v_id;

    RETURN v_id;
END;
$$ LANGUAGE plpgsql;

-- ---------------------------------------------------------------------
-- 6. FUNCTION: cancel_reservation
--    The owner or an admin may cancel a confirmed booking.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION cancel_reservation(
    p_reservation_id INTEGER,
    p_user_id        INTEGER
)
RETURNS VOID AS $$
DECLARE
    v_owner INTEGER;
    v_is_admin BOOLEAN;
BEGIN
    SELECT user_id INTO v_owner
    FROM   reservations
    WHERE  reservation_id = p_reservation_id AND status = 'confirmed';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Reservation % not found or already closed', p_reservation_id;
    END IF;

    SELECT (ro.role_name = 'admin') INTO v_is_admin
    FROM   users u JOIN roles ro ON ro.role_id = u.role_id
    WHERE  u.user_id = p_user_id;

    IF v_owner <> p_user_id AND NOT COALESCE(v_is_admin, FALSE) THEN
        RAISE EXCEPTION 'Only the owner or an admin can cancel this reservation'
            USING ERRCODE = 'insufficient_privilege';
    END IF;

    UPDATE reservations
    SET    status = 'cancelled'
    WHERE  reservation_id = p_reservation_id;
END;
$$ LANGUAGE plpgsql;

-- ---------------------------------------------------------------------
-- 7. FUNCTION: complete_past_reservations
--    Marks confirmed bookings whose date has passed as 'completed'.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION complete_past_reservations()
RETURNS INTEGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    UPDATE reservations
    SET    status = 'completed'
    WHERE  status = 'confirmed' AND booking_date < CURRENT_DATE;

    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END;
$$ LANGUAGE plpgsql;
