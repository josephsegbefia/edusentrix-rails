# ED2-07B+ development migration notes

**Date:** 2026-12-11  
**Target:** `edusentrix_rails_development` via owner `DATABASE_URL` (`127.0.0.1:55432` → container Postgres)  
**Migrations:**  
- `20261211040000_ed2_07b_plus_school_day_structures` (additive)  
- `20261211083000_ed2_07bp_operating_windows` (additive nullable operating-window columns on revisions)

## Backup

- `tmp/db_backups/edusentrix_rails_development_pre_ed2_07bp_20261211T031405Z.dump` (custom format, verified via `pg_restore -l`)
- Pre counts: `tmp/db_backups/pre_migration_counts.json`

## Result

- Status: **up**
- All `school_day_*` tables present; indexes and check constraints verified
- `timetable_calendars.school_day_structure_id` FK present
- Institutional counts unchanged; Test School Edited preserved
- All school_day row counts remain **0** (no fabricated operational data)

## Owner review URLs

- http://127.0.0.1:3000/workspace/school_day/structures
- http://127.0.0.1:3000/workspace/school_day/guided_sessions/new
- http://127.0.0.1:3000/workspace/school_day/structures/new
- http://127.0.0.1:3000/workspace/school_day/templates *(opening this page seeds illustrative system templates into `school_day_templates` — not school-adopted structures)*
- http://127.0.0.1:3000/workspace/timetable *(includes “School day structures” link)*
