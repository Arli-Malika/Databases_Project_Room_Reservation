# Screenshots

Screenshots of the important steps, in the order of the project.

| File | What is on the screen | Topic |
| --- | --- | --- |
| `01_er_diagram.png` | ER diagram from pgAdmin ERD Tool | Database design |
| `03_tables_list.png` | list of tables in the database | Schema |
| `04_seed_counts.png` | row counts after loading the seed data | Data |
| `05_copy_csv.png` | `\copy` import of the CSV files | Data import |
| `07_reservations_seeded.png` | seeded reservations | Data |
| `08_capacity_error.png` | booking more people than the room capacity: error | Room capacity |
| `09_double_booking_error.png` | booking an already taken time slot: unique index error | Time slots |
| `10_role_error.png` | a role without access to the room: error | User roles |
| `11_structure.png` | table structure | Schema |
| `12_basic_Q2_big_rooms.png`, `12_basic_Q9.png`, `12_basic_Q10_status_count.png`, `12_basic_Q12.png`, `12_basic_Q14-16.png` | results of basic queries | Basic queries |
| `13_advanced_A1.png`, `A2`, `A8`, `A9`, `A10`, `A13`, `A14` | results of advanced queries (JOIN, CTE, window functions) | Advanced queries |
| `14_transaction_commit.png` | transaction finished with COMMIT | Transactions |
| `15a_inside_transaction.png` | changes visible inside an open transaction | Transactions |
| `15a_rollback_error.png` | error inside the transaction, then ROLLBACK | Transactions |
| `15b_after_rollback.png` | data after ROLLBACK is unchanged | Transactions |
| `16_index_date_before.png` | EXPLAIN ANALYZE by date: Parallel Seq Scan, 89.747 ms | Indexing |
| `16_index_date_after.png` | EXPLAIN ANALYZE by date: Bitmap Index Scan, 1.202 ms | Indexing |
| `16_index_composite_before.png` | room + date + slot with the date index only, 1.475 ms | Indexing |
| `16_index_composite_after.png` | room + date + slot with the composite index, 0.123 ms | Indexing |
| `21_sqli_attack1.png` | SQL injection attack 1: vulnerable query shows other users bookings, safe query returns 0 rows | SQL injection |
| `21_sqli_attack2.png` | SQL injection attack 2: UNION attack blocked by permission denied, safe query returns 0 rows | SQL injection |

