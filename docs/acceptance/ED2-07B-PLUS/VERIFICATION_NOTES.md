# ED2-07B+ acceptance verification notes

## Database

| Environment | `school_day_*` tables |
|---|---|
| Test | Migrated (`20261211040000_ed2_07b_plus_school_day_structures`) |
| Development (owner-managed) | **Not migrated** — owner must approve `bin/rails db:migrate` before browser review on this DB |

No fabricated operational school-day structures, templates adopted by Test School, or timetable rows were inserted into the owner development database.

## Automated workflows verified (isolated test DB)

1. Core owner opens `/workspace/school_day/structures` without Timetable entitlement
2. Teacher cannot create structures
3. Create draft → save activities → approve revision
4. Cross-tenant structure access rejected
5. Guided questionnaire → generate candidates → select → designer draft
6. Scenario matrix A–I (basic day, Friday, mixed levels, multi-campus, shifts, fixed conflict, revision archive, Core planning, schema version)
7. Planning engine contiguous vs aggregate minutes
8. Flexible recalculator preserves fixed anchors
9. EffectiveResolver ambiguity / class override

## Browser evidence

Owner-facing browser walkthrough requires development migration approval. Executable HTTP workflows above cover persistence and authorization. Visual evidence folder: capture under this directory after migrate (desktop / tablet / 390px).

## Performance (planning engine)

Sample inputs: 07:30–15:00, fixed lunch 12:00–13:00, durations [35,40,45] × periods [6,7,8]

- Elapsed: **~3 ms**
- Candidates returned: **9** (bounded by `MAX_CANDIDATES = 12`)

## Owner review URLs (after migrate)

- School day index: `/workspace/school_day/structures`
- Guided setup: `/workspace/school_day/guided_sessions/new`
- Templates: `/workspace/school_day/templates`
- Timetable overview (link to Core structures): `/workspace/timetable`
