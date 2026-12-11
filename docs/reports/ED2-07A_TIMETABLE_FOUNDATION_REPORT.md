# ED2-07A — Timetable foundation report

**Date:** 2026-12-11  
**Prerequisite:** ED2-06J commercial closure **GO** (477/4995, Brakeman 0)  
**Disposition:** **GO for subsequent Timetable implementation slices** · **NO-GO** operational/purchasable Timetable · **NO-GO** ED2-08

## 1. ED2-06J carry-forward

Working commercial policies accepted; prices unpublished; live payments blocked. See `ED2-06J_FORMAL_COMMERCIAL_CLOSURE_REPORT.md`.

## 2. V1 source inspection evidence

Read-only inspection of `edusentrix-web-nextjs` (detailed inventory from [V1 Timetable exploration](c20ea204-9eea-4bcf-be6d-437f3ee19969)):

| Area | Paths |
|------|-------|
| Core lib | `src/lib/timetable/{conflicts,validate,publish,recompute-conflicts,slot-write-conflicts,get-draft-version,scheduleSettings,feature-flags,parity,...}.ts` |
| Models | `TimetableVersion`, `TimetableSlot`, `TimetableConflict`, `TimetableChangeLog`, `ScheduleChangeEvent`, `SchoolDailySchedule` |
| Primary edit UX | `ClassScheduleTab` / `ClassTimetableEditor` (class-detail), **not** a school-wide master page |
| Admin APIs | Class-scoped slots + `/api/admin/timetable/{versions,master,parity,schedule-events}` |
| Specs | `docs/MASTER_TIMETABLE_REBOOT_SPEC.md`, `SCHEDULE_SETTINGS_SPEC.md`, `edusentrix-timetable-remediation-spec.md` |
| Prior extraction | `docs/discovery/ED2-00B_TIMETABLE_AND_TEACHING_RULES.md` |

**Observed behaviour:**

- **Manual** class-first scheduling only (interval overlap checks; no solver/backtracking generator).
- Hard conflicts: teacher/class overlap; write-time room overlap; period alignment; reference integrity.
- Draft → recompute → publish blocked on open **error** conflicts; prior published archived.
- Clone/seed draft from published; stale published markers when assignments/daily schedule change.
- Leo coach is **advisory only** (no slot writes). Contact-hours are UI hints, not publish blockers.
- Students required only for student/parent **read** scopes — not to build/publish grids.

**V1 defects / gaps not to port:**

- Module **sunset flags default OFF** (disabled unless env explicitly enables).
- **No** `/admin/timetable` page; master API is read-only aggregate; `useMasterTimetable` unused.
- Parity report is a **stub** (empty expected/actual); assignment-schedule backfill orphaned after schedule fields removed.
- User doc `content/docs/timetable/master-timetable.md` partly stale vs read-only master API.
- Conflict/slot pagination caps risk missing conflicts at large schools.

**Not observed:** production CP/SAT auto-generation (O-11 / intelligent generation is a V2 addition).

## 3. V1 vs V2 comparison

| Topic | V1 | V2 direction |
|-------|----|--------------|
| Conflict engine | Keep / harden (incl. room at write-time) | `ConflictDetector` + hard/soft registry; never downgrade hard→soft |
| Draft/publish | Keep | `Version` statuses; never auto-publish |
| Master planner UX | Missing page (R-26) | Dedicated Timetable workspace in later slices (class + school views) |
| Intelligent generation | Explicitly out of V1 reboot scope | Hybrid Ruby heuristic first; optional CP-SAT later (owner-approved) |
| Architecture | Next/Mongo + feature-flag sunset | Rails/Postgres domain; no blind port of flags/stubs |
| Prerequisites | Class + daily schedule + assignments | Explicit readiness; **no student import required** |
| Export PDF/CSV | Not found for class/master | Planned in later distribution slice |
| Leo / AI | Advisory coach only | Optional Intelligence later; never silent publish |

## 4. Effective subject offerings

Implemented `Academics::EffectiveSubjectOfferings`:

- Level-wide + class-specific rows dedupe by `subject_id`
- Class-specific wins
- Archived excluded
- Verified by isolated test (no mutation of owner Test School data)

## 5. Domain foundation delivered

Migration `20261211033000_ed2_07a_timetable_foundation` + models under `Timetable::*`.  
Services: constraints registry, conflict detector, publisher, readiness.  
Permissions expanded (`configure`, `generate`, `export`) without marking Catalogue `implemented`.

## 6. Constraints

Hard/soft catalogue in `Timetable::Constraints::Registry`. Hard→soft downgrade rejected at model validation.

## 7. Generation recommendation

See `docs/architecture/ED2_TIMETABLE_GENERATION_ENGINE_DECISION.md` — hybrid Ruby first; no external service installed in 07A.

## 8. UX / distribution (specified, not built)

Journey and distribution surfaces documented in `ED2_TIMETABLE_SPEC.md`. Preserve Modern Violet / existing shell. No unfinished operational Timetable nav exposed.

## 9. Test evidence (07A slice)

`test/services/timetable/foundation_test.rb`, `test/services/academics/effective_subject_offerings_test.rb` — green in slice run (9 runs / 31 assertions with auth catalogue).

**Full suite after 07A:** 483 runs / 5015 assertions / 0 failures / 0 errors / 0 skips · Brakeman 0.

## 10. Remaining product decisions

- Exact default teaching-day templates by country/curriculum pack  
- Whether rooms are mandatory at pilot (V1 used optional `roomId` + classroom labels)  
- Soft-constraint weights / quality scoring formula  
- Phase B CP-SAT approval criteria  
- Historical timetable retention after entitlement expiry (align with commercial historical_readonly)  
- Double-period / same-window allocation rules (V1 unique index blocked duplicate class period windows)  
- Whether advisory Leo-style coaching returns in Intelligence (never as auto-schedule)

## 11. No-fake-data

No timetable versions/allocations seeded into owner-managed development DB. Timetable remains Catalogue `planned`.

## 12. GO / NO-GO

| Scope | Decision |
|-------|----------|
| Proceed to ED2-07B configuration/generation implementation | **GO** after owner review of 07A |
| Mark Timetable operational or purchasable | **NO-GO** |
| Begin ED2-08 Finance | **NO-GO** |
