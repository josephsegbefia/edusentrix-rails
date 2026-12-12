# Owner draft inspection (read-only) — ED2-07S-R1

**Database:** `postgres://…@127.0.0.1:55432/edusentrix_rails_development`  
**Inspected:** 2026-12-11  
**Writes:** none

## Session `395bede2-8612-46d0-ba24-aee86ddff5c3`

| Field | Value |
| --- | --- |
| status | `in_progress` |
| current_question | `q.arrival_dismissal` |
| q.opens_closes | confirmed `06:30` / `06:00` (**invalid**) |
| Retained answers | approach, scope, operating_days, group_weekdays, routine_name, opens_closes |
| metadata | `{ "contract": "ed2-07s.1" }` |

## R1 handling

- Do **not** delete or silently rewrite this draft.
- Resume path uses `Scheduling::DraftConverter` → visual editor document.
- Invalid opens/closes retained for correction; operational confirmation blocked until valid.
