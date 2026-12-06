-- =====================================================================
-- 02_schema.sql
-- Project : StudyRoom AUCA - University Study Room Reservation System
-- Labs    : 6 (tables, types, constraints), 7 (primary keys),
--           8 (foreign keys), 9 (design / normalization)
-- Run in  : pgAdmin Query Tool, connected to study_rooms_db
-- =====================================================================

-- Clean re-run: drop in reverse dependency order
DROP TABLE IF EXISTS reservation_log CASCADE;
DROP TABLE IF EXISTS reservations    CASCADE;
DROP TABLE IF EXISTS room_amenities  CASCADE;
DROP TABLE IF EXISTS amenities       CASCADE;
DROP TABLE IF EXISTS rooms           CASCADE;
DROP TABLE IF EXISTS time_slots      CASCADE;
DROP TABLE IF EXISTS buildings       CASCADE;
DROP TABLE IF EXISTS users           CASCADE;
DROP TABLE IF EXISTS roles           CASCADE;

-- ---------------------------------------------------------------------
-- roles: user roles and the booking limits that come with each role
-- role_level orders the roles (student < faculty < admin) so that a room
-- can say "only this role or higher may book me".
-- ---------------------------------------------------------------------
CREATE TABLE roles (
    role_id             SERIAL       PRIMARY KEY,
    role_name           VARCHAR(20)  NOT NULL UNIQUE,
    role_level          INTEGER      NOT NULL UNIQUE CHECK (role_level > 0),
    max_weekly_bookings INTEGER      NOT NULL CHECK (max_weekly_bookings > 0),
    max_days_ahead      INTEGER      NOT NULL CHECK (max_days_ahead > 0)
);

-- ---------------------------------------------------------------------
-- users: students, faculty members and administrators
-- ---------------------------------------------------------------------
CREATE TABLE users (
    user_id    SERIAL       PRIMARY KEY,
    role_id    INTEGER      NOT NULL REFERENCES roles (role_id),
    full_name  VARCHAR(100) NOT NULL,
    email      VARCHAR(100) NOT NULL UNIQUE,
    student_id VARCHAR(20)  UNIQUE,                 -- NULL for staff
    is_active  BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_users_email CHECK (email LIKE '%_@_%._%')
);

-- ---------------------------------------------------------------------
-- buildings: university buildings with opening hours
-- ---------------------------------------------------------------------
CREATE TABLE buildings (
    building_id   SERIAL       PRIMARY KEY,
    building_name VARCHAR(50)  NOT NULL UNIQUE,
    opens_at      TIME         NOT NULL DEFAULT '08:00',
    closes_at     TIME         NOT NULL DEFAULT '20:00',
    CONSTRAINT chk_buildings_hours CHECK (closes_at > opens_at)
);

-- ---------------------------------------------------------------------
-- rooms: study rooms; capacity limits attendees, min_role_id limits who
-- may book the room (e.g. a seminar hall for faculty and admins only)
-- ---------------------------------------------------------------------
CREATE TABLE rooms (
    room_id     SERIAL      PRIMARY KEY,
    building_id INTEGER     NOT NULL REFERENCES buildings (building_id)
                            ON DELETE RESTRICT,
    min_role_id INTEGER     NOT NULL REFERENCES roles (role_id),
    room_number VARCHAR(10) NOT NULL,
    floor       INTEGER     NOT NULL CHECK (floor >= 0),
    capacity    INTEGER     NOT NULL CHECK (capacity > 0),
    room_type   VARCHAR(20) NOT NULL DEFAULT 'study'
                CHECK (room_type IN ('study', 'group', 'seminar', 'computer')),
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_rooms_building_number UNIQUE (building_id, room_number)
);

-- ---------------------------------------------------------------------
-- amenities and room_amenities: many-to-many between rooms and equipment
-- room_amenities uses a COMPOSITE primary key (lab 7)
-- ---------------------------------------------------------------------
CREATE TABLE amenities (
    amenity_id   SERIAL      PRIMARY KEY,
    amenity_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE room_amenities (
    room_id    INTEGER NOT NULL REFERENCES rooms (room_id)
                       ON DELETE CASCADE,
    amenity_id INTEGER NOT NULL REFERENCES amenities (amenity_id)
                       ON DELETE CASCADE,
    quantity   INTEGER NOT NULL DEFAULT 1 CHECK (quantity > 0),
    PRIMARY KEY (room_id, amenity_id)
);

-- ---------------------------------------------------------------------
-- time_slots: the fixed grid of bookable periods in one day
-- ---------------------------------------------------------------------
CREATE TABLE time_slots (
    slot_id    SERIAL PRIMARY KEY,
    start_time TIME   NOT NULL UNIQUE,
    end_time   TIME   NOT NULL,
    CONSTRAINT chk_slot_times CHECK (end_time > start_time)
);

-- ---------------------------------------------------------------------
-- reservations: one row = one room, on one date, in one time slot
-- ---------------------------------------------------------------------
CREATE TABLE reservations (
    reservation_id SERIAL      PRIMARY KEY,
    user_id        INTEGER     NOT NULL REFERENCES users (user_id),
    room_id        INTEGER     NOT NULL REFERENCES rooms (room_id),
    slot_id        INTEGER     NOT NULL REFERENCES time_slots (slot_id),
    booking_date   DATE        NOT NULL,
    attendees      INTEGER     NOT NULL CHECK (attendees > 0),
    purpose        VARCHAR(200),
    status         VARCHAR(10) NOT NULL DEFAULT 'confirmed'
                   CHECK (status IN ('confirmed', 'cancelled', 'completed')),
    created_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- TIME SLOT LOGIC: a room can have only ONE confirmed booking per date+slot.
-- It is a partial unique index, so cancelled bookings never block new ones.
CREATE UNIQUE INDEX uq_room_date_slot_active
    ON reservations (room_id, booking_date, slot_id)
    WHERE status = 'confirmed';

-- A user cannot be in two rooms at the same date+slot.
CREATE UNIQUE INDEX uq_user_date_slot_active
    ON reservations (user_id, booking_date, slot_id)
    WHERE status = 'confirmed';

-- ---------------------------------------------------------------------
-- reservation_log: audit trail, filled automatically by a trigger
-- (see 06_views_functions_triggers.sql)
-- ---------------------------------------------------------------------
CREATE TABLE reservation_log (
    log_id         SERIAL      PRIMARY KEY,
    reservation_id INTEGER     NOT NULL REFERENCES reservations (reservation_id)
                               ON DELETE RESTRICT,
    action         VARCHAR(20) NOT NULL,
    old_status     VARCHAR(10),
    new_status     VARCHAR(10),
    changed_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);
