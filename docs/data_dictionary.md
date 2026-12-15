# Data dictionary

## roles
| Column | Type | Constraints |
| --- | --- | --- |
| role_id | SERIAL | PRIMARY KEY |
| role_name | VARCHAR(20) | NOT NULL, UNIQUE |
| role_level | INTEGER | NOT NULL, UNIQUE, CHECK > 0 |
| max_weekly_bookings | INTEGER | NOT NULL, CHECK > 0 |
| max_days_ahead | INTEGER | NOT NULL, CHECK > 0 |

## users
| Column | Type | Constraints |
| --- | --- | --- |
| user_id | SERIAL | PRIMARY KEY |
| role_id | INTEGER | NOT NULL, FK to roles |
| full_name | VARCHAR(100) | NOT NULL |
| email | VARCHAR(100) | NOT NULL, UNIQUE, CHECK email format |
| student_id | VARCHAR(20) | UNIQUE, NULL for staff |
| is_active | BOOLEAN | NOT NULL, DEFAULT TRUE |
| created_at | TIMESTAMP | NOT NULL, DEFAULT CURRENT_TIMESTAMP |

## buildings
| Column | Type | Constraints |
| --- | --- | --- |
| building_id | SERIAL | PRIMARY KEY |
| building_name | VARCHAR(50) | NOT NULL, UNIQUE |
| opens_at | TIME | NOT NULL, DEFAULT 08:00 |
| closes_at | TIME | NOT NULL, DEFAULT 20:00, CHECK closes_at > opens_at |

## rooms
| Column | Type | Constraints |
| --- | --- | --- |
| room_id | SERIAL | PRIMARY KEY |
| building_id | INTEGER | NOT NULL, FK to buildings, ON DELETE RESTRICT |
| min_role_id | INTEGER | NOT NULL, FK to roles |
| room_number | VARCHAR(10) | NOT NULL, UNIQUE with building_id |
| floor | INTEGER | NOT NULL, CHECK >= 0 |
| capacity | INTEGER | NOT NULL, CHECK > 0 |
| room_type | VARCHAR(20) | NOT NULL, DEFAULT study, CHECK study / group / seminar / computer |
| is_active | BOOLEAN | NOT NULL, DEFAULT TRUE |

## amenities
| Column | Type | Constraints |
| --- | --- | --- |
| amenity_id | SERIAL | PRIMARY KEY |
| amenity_name | VARCHAR(50) | NOT NULL, UNIQUE |

## room_amenities
| Column | Type | Constraints |
| --- | --- | --- |
| room_id | INTEGER | FK to rooms, ON DELETE CASCADE, part of PRIMARY KEY |
| amenity_id | INTEGER | FK to amenities, ON DELETE CASCADE, part of PRIMARY KEY |
| quantity | INTEGER | NOT NULL, DEFAULT 1, CHECK > 0 |

## time_slots
| Column | Type | Constraints |
| --- | --- | --- |
| slot_id | SERIAL | PRIMARY KEY |
| start_time | TIME | NOT NULL, UNIQUE |
| end_time | TIME | NOT NULL, CHECK end_time > start_time |

## reservations
| Column | Type | Constraints |
| --- | --- | --- |
| reservation_id | SERIAL | PRIMARY KEY |
| user_id | INTEGER | NOT NULL, FK to users |
| room_id | INTEGER | NOT NULL, FK to rooms |
| slot_id | INTEGER | NOT NULL, FK to time_slots |
| booking_date | DATE | NOT NULL |
| attendees | INTEGER | NOT NULL, CHECK > 0 |
| purpose | VARCHAR(200) | |
| status | VARCHAR(10) | NOT NULL, DEFAULT confirmed, CHECK confirmed / cancelled / completed |
| created_at | TIMESTAMP | NOT NULL, DEFAULT CURRENT_TIMESTAMP |

Partial unique indexes: `uq_room_date_slot_active` (room, date, slot) and `uq_user_date_slot_active` (user, date, slot), both WHERE status = 'confirmed'.

## reservation_log
| Column | Type | Constraints |
| --- | --- | --- |
| log_id | SERIAL | PRIMARY KEY |
| reservation_id | INTEGER | NOT NULL, FK to reservations, ON DELETE RESTRICT |
| action | VARCHAR(20) | NOT NULL |
| old_status | VARCHAR(10) | |
| new_status | VARCHAR(10) | |
| changed_at | TIMESTAMP | NOT NULL, DEFAULT CURRENT_TIMESTAMP |
