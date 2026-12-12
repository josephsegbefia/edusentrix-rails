# ED2-07S-02 — Unified Scheduling Foundation Report

**Date:** 2026-12-11  
**Status:** Backend foundation complete — stop for foundation review  
**Owner DB:** Migrated on owner request (`20261211180000` **up** on `127.0.0.1:55432/edusentrix_rails_development`)  
**Evidence:** `docs/acceptance/ED2-07S-02/`

## Verdict

ED2-07S-02 delivers the Core + Timetable backend foundation required by ED2-07S-03:

- Named routines, intervals, assignments, setup sessions
- Actual-time Timetable allocations (optional `time_slot_id`)
- Shared half-open interval conflict detection
- Structured/flexible composition, double periods, free-time suggestions
- Readiness redesign (manual / snapshot / generation / publication)
- Generation-input contract `ed2-07s.1`
- Free Core permissions (`scheduling.week.*`)
- Isolated migration rehearsal succeeded; owner development DB untouched

No production School week UI, no solver, no publication workflow, no Finance, no external AI.

---

## 1. Implemented domain architecture

| Layer | Responsibility |
|---|---|
| `SchedulingRoutine` | Named reusable school-week routine (structured / flexible / mixed_segment) |
| `SchedulingRoutineInterval` | Clock-time intervals with classification, placement, provenance |
| `SchedulingRoutineAssignment` | Applicability (weekdays, campus, level, class, shift, dates, priority) |
| `SchedulingSetupSession` | Adaptive draft answers for future one-question UI |
| `Timetable::Allocation` | Authoritative day + start + end (+ optional structured slot) |
| `Timetable::TimeSlot` | Optional structured catalogue; explicit source-of-truth contract |

School Day tables/code were **not** restored.

## 2. Models, relationships and constraints

- UUID PKs; school/organisation tenancy on routines, assignments, sessions
- Check constraints for status/approach/classification/placement/provenance
- Assignment `dependent: :restrict_with_exception` on routines
- Interval duration must match clock span when both present
- Allocation times required; duration consistent; slot times must match when slot present
- TimeSlot `source` ∈ `manual` | `derived_from_routine` (derived requires routine FK)

## 3. Migration inventory and impact

| Migration | Purpose |
|---|---|
| `db/migrate/20261211180000_ed2_07s_02_unified_scheduling_foundation.rb` | Create scheduling_* tables; evolve time_slots + allocations |

**Allocation evolution:**

- Add `starts_at_local`, `ends_at_local`, `duration_minutes` (NOT NULL after backfill)
- Backfill from linked `timetable_time_slots`
- Make `time_slot_id` nullable
- Partial unique index when `time_slot_id IS NOT NULL`
- Index on `(version_id, day_of_week, class_section_id, starts_at_local)`

**TimeSlot evolution:** `weekdays`, `scheduling_routine_id`, `source`

## 4. Source-of-truth ownership

| Concern | Authority |
|---|---|
| Core operating day / named routine intervals | `SchedulingRoutine` + intervals |
| Timetable subject/teacher/room placement | `Timetable::Allocation` clock times |
| Optional structured period catalogue | `Timetable::TimeSlot` when `source=manual` |
| Derived slot metadata | `source=derived_from_routine` — **not** independently editable competing definition |
| Automatic Core → TimeSlot projection | **Not implemented** (by design) |

## 5. TimeSlot evolution

Retained as optional structured catalogue. No automatic projection from Core routines. Weekday scoping column added for future per-day catalogues.

## 6. Actual-time allocation implementation

`Timetable::Allocation` derives times from slot on create when missing; validates consistency; flexible placements omit `time_slot_id`. Placement service: `Timetable::AllocationPlacer`.

## 7. Structured period calculations

`Scheduling::DayComposer` — deterministic periods from teaching start, duration, optional count/end, fixed + relative activities, free-time remainder. Incompatible count+end → error finding (no silent rewrite).

## 8. Flexible teaching availability

Flexible windows as `flexible_teaching` intervals; no fabricated TimeSlots required for allocations.

## 9. Fixed and relative activities

Fixed clock activities retained during recalculation; relative `after_period` recalculates; overlaps → machine-readable findings.

## 10. Double-period semantics

`Scheduling::DoublePeriodService` combines/splits adjacent ordinary units; rejects barriers (break/meal/protected/required transition); preserves ordinary unit list + instructional minutes.

## 11. Free-time calculations

`Scheduling::TimeMath.remaining` + `Scheduling::FreeTimeAdvisor` (suggestions only; never auto-apply).

## 12. Routine applicability resolution

`Scheduling::ApplicabilityResolver` — specificity scoring; equal specificity multi-routine → `ambiguous_routine_applicability` error. Lifecycle refuses silent replacement of overlapping actives.

## 13. Draft persistence

`SchedulingSetupSession` + `Scheduling::SetupSessionService` (questions, answers with provenance, resume, preview, materialize draft routine). Preview does not confirm.

## 14. Routine lifecycle

`Scheduling::RoutineLifecycle` — confirm / supersede / archive / safe destroy; optimistic `lock_version`; explicit confirmation; historical confirmed revisions preserved.

## 15. Universal conflict detection

`Timetable::ConflictDetector` uses half-open actual-time overlaps for teacher/class/room; adjacent ≠ overlap; protected Core activities; peer versions only when simultaneously effective (not alternative drafts of same calendar).

## 16. Concurrency protection

`AllocationPlacer`: transaction + sorted row locks + `pg_advisory_xact_lock` + post-insert conflict rollback.  
**Limitation:** advisory locks are database-local (documented in service).

## 17. Readiness redesign

`Timetable::ConfigurationReadiness`:

- Replaced obsolete mandatory `school_day` check with `scheduling_foundation`
- Numbered periods not mandatory for flexible-only schools
- Distinguishes manual / snapshot / generation / publication
- `ready_for_generation_request?` remains **false** (solver not implemented)
- Missing availability ≠ unrestricted

## 18. Generation-input contract

`Timetable::GenerationInputBuilder::SCHEMA_VERSION = "ed2-07s.1"`  
Compatible with legacy `ed2-07b.*` / `ed2-07bp.*` readers for historical snapshots; **new** snapshots omit `school_day_structures` and include routines/windows/protected/doubles/transitions/actual-time constraints. School timezone from institutional config (no silent Africa/Accra default when school timezone present).

## 19. Historical preservation

Allocation clock times are stored on the allocation row; routine edits do not rewrite historical timetable allocations. Legacy snapshot JSON remains opaque/immutable.

## 20. Authorization and entitlements

| Permission | Domain | Entitlement |
|---|---|---|
| `scheduling.week.manage` | core | Free Core |
| `scheduling.week.read` | core | Free Core |
| `scheduling.week.confirm` | core | Free Core |
| Capability `core.scheduling.week` | core | `solution_key: nil` |

Granted to organisation_owner, school_owner, school_administrator.  
`Scheduling::Authorization` enforces tenant isolation for routines. Timetable paid boundaries unchanged.

## 21. Exact test and security results

| Gate | Result | Evidence |
|---|---|---|
| Focused scheduling + timetable | **29 runs, 103 assertions, 0 failures** | `gates/focused-domain-tests.log` |
| Full Rails suite | **526 runs, 5184 assertions, 0 failures, 0 errors, 0 skips** | `gates/full-rails-test.log` |
| Zeitwerk | All good | `gates/quality-gates.log` |
| Brakeman | **0 warnings** | `gates/brakeman.log` |
| bundler-audit | ViewComponent advisory **retained as release gate** (unchanged) | `gates/quality-gates.log` |
| Tailwind build | OK | `gates/quality-gates.log` |

### Regression test changes

- `Timetable::ConfigurationReadinessTest` updated: removed obsolete mandatory `school_day` assertion; asserts `scheduling_foundation` + `ed2-07s.1`; adds flexible-only readiness case.
- Coverage expanded, not weakened.

## 22. Isolated migration rehearsal evidence

| Item | Value |
|---|---|
| Target | `postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_s02_rehearsal` |
| Result | Migrated successfully (0.1893s) |
| Tables | `scheduling_routines`, `scheduling_routine_intervals`, `scheduling_routine_assignments`, `scheduling_setup_sessions` |
| School Day | Zero `school_day_*` tables |
| Log | `docs/acceptance/ED2-07S-02/gates/isolated-migrate-rehearsal.log` |

Fresh test DB prepare also succeeded against `edusentrix_rails_test` on `:55432`.

## 23. Owner migration requirements

**Do not run until owner authorizes.**

```bash
# Verify target is OrbStack owner development DB on 55432 — not default 5432
export DATABASE_URL="postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development"
bin/rails db:migrate:status | rg '20261211180000'   # expect: down
bin/rails db:migrate                                 # applies Ed207s02UnifiedSchedulingFoundation
bin/rails db:migrate:status | rg '20261211180000'   # expect: up
```

Impact: additive Core tables + allocation/time_slot columns; backfills allocation times from existing slots; makes `time_slot_id` optional.

## 24. Backend contracts ready for ED2-07S-03

Machine-readable services/contracts available:

- Approach selection via routine `approach` + setup `q.approach`
- One-question session contract (`SetupSessionService#contract_payload`)
- Named routines + weekday grouping answers
- Live composition (`DayComposer`), doubles, free-time findings
- Conflict explanations (`ConflictDetector` metadata + `Scheduling::Finding`)
- Timeline/breakdown/week data derivable from ordered intervals
- Confirmation via `RoutineLifecycle#confirm!`
- Draft recovery via `resume_or_start!`

UI must not re-implement business calculations independently of these services.

## 25. Remaining limitations and blockers

| Item | Status |
|---|---|
| ED2-07S-03 School week UI | Not started (intentional stop) |
| Solver / ED2-07C | Blocked; generation readiness stays false |
| Owner DB migrate | Pending authorization |
| Multi-primary advisory locks | Limitation documented |
| Cross-midnight schedules | Rejected unless explicitly flagged later |
| ViewComponent GHSA | Release gate retained |
| Production navigation for School week | Not exposed (no placeholder pages) |

### Implemented vs tested vs unverified

| Area | Implemented | Tested | Unverified |
|---|---|---|---|
| Models + migration | Yes | Rehearsal + suite | Owner DB apply |
| DayComposer / doubles / free time | Yes | Focused scenarios | Every edge school policy |
| Conflict + placer | Yes | Mixed/flex/concurrency | True multi-thread race under load |
| Applicability / lifecycle | Yes | Ambiguity + delete | All campus/shift permutations |
| Setup session | Yes | Persist + preview | Full question graph UX |
| Readiness + ed2-07s.1 | Yes | Readiness + snapshot tests | Consumer engines |
| UI contracts | Backend only | Service-level | Browser/UI |

---

## Stop condition

Foundation review requested. Do not begin ED2-07S-03 UI, ED2-07C, ED2-07D, publication, Finance, or external AI from this checkpoint.
