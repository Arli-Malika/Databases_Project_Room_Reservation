University Study Room Reservation System. Final project for the Databases course (PostgreSQL).

## Problem

Students and teachers need quiet rooms for group work, but booking is done by asking at a desk or in chats.
Rooms get double-booked, groups arrive that do not fit, and nobody knows which rooms are really used.

## Idea

- a user finds a free room for a date, a time slot and a group size;
- the database itself refuses wrong bookings (a taken slot, too many people, a role without access, a weekly limit);
- an administrator sees statistics about room load and peak hours;
- every change is kept in an audit log.

## Users and roles

| Role | Weekly bookings | Days ahead | Rooms |
| --- | --- | --- | --- |
| student | 3 | 7 | study, group and computer rooms |
| faculty | 6 | 14 | + seminar hall |
| admin | 20 | 30 | + board room, dashboard, can cancel any booking |

## The three core requirements

| Requirement | Where it lives |
| --- | --- |
| **Time slot logic** | `time_slots` (fixed 80-minute grid); partial unique index `uq_room_date_slot_active` allows one confirmed booking per room, date and slot; trigger checks the slot against building hours |
| **Room capacity** | `rooms.capacity`; trigger `check_reservation_rules` rejects `attendees > capacity` |
| **User roles** | `roles` (limits and level), `rooms.min_role_id` (who may book the room), PostgreSQL roles `app_user` and `report_reader` (who may touch the data) |

## Entities

`roles`, `users`, `buildings`, `rooms`, `amenities`, `room_amenities` (M:N), `time_slots`, `reservations`, `reservation_log`.
The ER diagram is in `docs/er_diagram.png` (by the pgAdmin ERD Tool).

