# ED2-07S-03 — Migration preflight (owner DB)

## Status

Migration `20261211180000_ed2_07s_02_unified_scheduling_foundation.rb` was applied to the owner OrbStack development database on **2026-12-11** after the owner hit `ActiveRecord::PendingMigrationError`.

Verified target at apply time:

- Host: `127.0.0.1`
- Port: **55432**
- Database: `edusentrix_rails_development`
- Status after: **up**

No additional schema migrations are required for ED2-07S-03 UI.

## Schema impact (already applied)

- New tables: `scheduling_routines`, `scheduling_routine_intervals`, `scheduling_routine_assignments`, `scheduling_setup_sessions`
- `timetable_allocations`: added clock times; `time_slot_id` nullable; backfilled from slots
- `timetable_time_slots`: `weekdays`, `scheduling_routine_id`, `source`

## Owner verification commands

```bash
export DATABASE_URL="postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development"
# Confirm port 55432 — never rely on implicit 5432
bin/rails db:migrate:status | rg '20261211180000'
# expect: up
```

## Recovery

Forward-only. If rollback is required, use a restored backup — down migration refuses unsafe flexible allocation states.

## Isolated rehearsal

Previously rehearsed on `edusentrix_rails_s02_rehearsal` (:55432). Evidence: `docs/acceptance/ED2-07S-02/gates/isolated-migrate-rehearsal.log`.
