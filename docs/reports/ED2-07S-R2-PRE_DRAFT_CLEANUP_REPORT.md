# ED2-07S-R2-PRE — Scheduling Draft Cleanup

**Date:** 2026-12-11  
**Status:** Ready for ED2-07S-R2 owner acceptance testing  
**Stop:** Do not begin ED2-07C or ED2-07D.  
**Commit / push / deploy:** Not performed.  
**Owner server restart:** Not performed.

Evidence: `docs/acceptance/ED2-07S-R2-PRE/browser/`

---

## 1. Verified database target

| Field | Value |
| --- | --- |
| Client host | `127.0.0.1` |
| Client port | **55432** (verified before cleanup; refused otherwise) |
| Database | `edusentrix_rails_development` |
| Username | `edusentrix` |
| `DATABASE_URL` | `postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development` |

Note: `inet_server_port()` inside the Docker container reports `5432` (container-internal). All cleanup used the host-mapped **55432** client connection only.

---

## 2. Backup location

```
tmp/backups/edusentrix_rails_development_20261211T204832Z_pre_r2_draft_cleanup.dump
```

- Format: PostgreSQL custom (`pg_dump --format=custom`)
- Size: ~397K
- TOC entries verified via `pg_restore --list`
- Created and verified **before** any draft deletion

---

## 3. Inspection — unfinished drafts before cleanup

### Scheduling routines

| Status | Count |
| --- | --- |
| draft | 0 |
| ready | 0 |
| active | 0 |
| superseded | 0 |
| archived | 0 |

No visual editor drafts, weekday exception drafts, draft intervals or draft assignments were present.

### Setup sessions

| School | Status | Count | Detail |
| --- | --- | --- | --- |
| Test School Edited | `in_progress` | 1 | id `395bede2-8612-46d0-ba24-aee86ddff5c3`, question `q.opens_closes`, 6 answers (invalid opens/closes retained from H2) |

### Protected inventory (must remain)

| Record | Count before |
| --- | --- |
| Schools | 7 |
| Campuses | 7 |
| Education levels | 17 |
| Class sections | 13 |
| Users | 17 |
| Timetable calendars / versions / slots | 0 / 0 / 0 |

No draft had timetable references. No protected cases required exclusion.

---

## 4. Records removed

Transactional cleanup via `Scheduling::DraftCleanup`:

| Model | Lifecycle | Removed |
| --- | --- | --- |
| `SchedulingSetupSession` | `in_progress` | **1** — `395bede2-8612-46d0-ba24-aee86ddff5c3` (Test School Edited) |
| `SchedulingRoutine` | draft/ready | 0 |
| `SchedulingRoutineInterval` | draft-owned | 0 |
| `SchedulingRoutineAssignment` | draft-owned | 0 |
| Skipped (protected) | — | 0 |

No fabricated operational schedules were created.

---

## 5. After cleanup

| Check | Result |
| --- | --- |
| Open / abandoned setup sessions | **0** |
| Draft / ready routines | **0** |
| Active / superseded / archived routines | unchanged (0) |
| Schools / levels / classes | **7 / 17 / 13** unchanged |
| Timetable tables | unchanged (empty) |
| Visiting School week auto-creates draft? | **No** (integration coverage) |
| Resume unfinished draft CTA | **Gone** when no drafts |
| Empty state primary action | **New schedule** |

---

## 6. Permanent draft management capability

Implemented so administrators can remove unfinished drafts without developer intervention:

| Capability | Surface |
| --- | --- |
| Discard questionnaire draft | `POST /workspace/school_week/discard_draft` — empty-state + resume banner |
| Discard draft/ready routine | ActionMenu **Discard draft** → `POST .../routines/:id/discard` (destroy remains for compatibility) |
| Confirmation | EduSentrix `turbo_confirm` + `data-confirm-*` destructive dialog copy |
| Authorization | `scheduling.week.manage` + school tenant checks |
| Domain safety | `Scheduling::RoutineLifecycle#discard_draft!` — only `draft`/`ready`, never confirmed/active/superseded/archived; deletes exclusive assignments/intervals first; blocks timetable-referenced routines |
| Bulk helper | `Scheduling::DraftCleanup` for dependency-aware unfinished draft removal |

UI follows `.cursor/rules/edusentrix-ui-standard.mdc` (ActionMenu + existing confirm patterns; no unrelated redesign).

---

## 7. Test results

| Suite | Result |
| --- | --- |
| `test/services/scheduling/draft_cleanup_test.rb` | Pass |
| `test/integration/workspace/school_week_discard_draft_test.rb` | Pass |
| `test/integration/workspace/school_week_test.rb` | Pass |
| `test/services/scheduling/unified_foundation_test.rb` | Pass |
| `test/integration/workspace_school_week_r2_pre_browser_test.rb` | Pass (screenshots captured) |

Focused discard + school-week regressions: **29 runs, 134 assertions, 0 failures** (plus dedicated R2-PRE browser evidence test).

---

## 8. Remaining limitations

- Owner browser screenshots of **Test School Edited** were captured via isolated Selenium against a clean fixture school (same empty-state UX). Refresh the owner app tab to see the live clean workspace; the owner server was **not** restarted.
- No scene-specific `empty-school-week` art beyond the R1 catalogue asset already in use.
- `bundler-audit` ViewComponent / `image_processing` advisories remain release gates (unchanged by this cleanup).

---

## 9. Stop

ED2-07S-R2-PRE draft cleanup is complete. Ready for **ED2-07S-R2** owner acceptance testing.
