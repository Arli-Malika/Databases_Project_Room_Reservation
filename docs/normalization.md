# Normalization (lab 9)

## Starting point: one flat table

An unnormalized first draft of the booking data could look like this:

| booking | user_name | user_email | role | role_weekly_limit | room | building | capacity | equipment | date | time |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Aida | aida@... | student | 3 | 101 | Main | 4 | Whiteboard | 2026-12-07 | 08:00-09:20 |
| 2 | Aida | aida@... | student | 3 | 202 | Main | 20 | Computers, Projector | 2026-12-08 | 11:10-12:30 |

Problems: the user, the role and the room are repeated in every booking (update anomalies);
`equipment` holds several values in one cell; the weekly limit depends on the role, not on the booking.

## 1NF: atomic values, no repeating groups

`equipment` is split out. One row = one value. Equipment becomes `amenities`,
and the link "a room has this equipment" becomes the table `room_amenities`.

## 2NF: no partial dependency on part of a key

In `room_amenities` the key is (`room_id`, `amenity_id`); `quantity` depends on both, so it stays there.
Facts about the room only (`capacity`, `floor`) depend on `room_id` alone, so they live in `rooms`;
facts about the equipment name live in `amenities`.

## 3NF: no transitive dependencies

- `role_weekly_limit` depends on `role`, and `role` depends on the user: user -> role -> limit. The role data moves to `roles`.
- `building` opening hours depend on the building, not on the room: they live in `buildings`.
- Slot start and end times depend on the slot, not on the booking: they live in `time_slots`.

## Result

| Table | Primary key | Foreign keys |
| --- | --- | --- |
| roles | role_id | - |
| users | user_id | role_id |
| buildings | building_id | - |
| rooms | room_id | building_id, min_role_id |
| amenities | amenity_id | - |
| room_amenities | (room_id, amenity_id) | room_id, amenity_id |
| time_slots | slot_id | - |
| reservations | reservation_id | user_id, room_id, slot_id |
| reservation_log | log_id | reservation_id |

Every non-key column depends on the key, the whole key and nothing but the key (3NF).

## Deliberate decisions

- `reservations.status` keeps cancelled bookings instead of deleting them, so the history and the audit log stay valid.
- `role_level` lets a room say "this role or higher", without a separate permission table.
