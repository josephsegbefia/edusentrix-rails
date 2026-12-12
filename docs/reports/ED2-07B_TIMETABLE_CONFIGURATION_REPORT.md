# ED2-07B — Timetable Configuration Report

**Date:** 2026-12-11  
**Disposition:** Configuration experience implemented; generation engine NOT started  
**Commercial availability:** still planned / not purchasable operationally

## Reused ED2-07A foundation

Calendars, time slots, lesson requirements, teacher availability, rooms, constraint rules, versions, generation_requests, conflict detector, publisher, EffectiveSubjectOfferings, Constraints::Registry.

## Implemented

1. Workspace Timetable overview + calendars CRUD (teaching days, campus/school scope, academic year).
2. Teaching periods / breaks configuration with validation (overlap, duration, ordering).
3. Lesson requirements CRUD + bulk preview/confirm (effective offering enforcement).
4. Administrator-managed teacher availability (self-service unavailable).
5. Rooms/facilities optional catalogue (`facility_type` in metadata).
6. Constraint UI — hard always on; soft enable/disable with weight.
7. `Timetable::ConfigurationValidator`, `ConfigurationReadiness`, `GenerationInputBuilder`.
8. Immutable validated configuration snapshots (`Timetable::Version` status `validated`, source `configuration_snapshot`).
9. Access via entitlement **or** test-only bypass (`Rails.env.test?` / `EDUSENTRIX_TIMETABLE_CONFIG_TEST_BYPASS=1`) — does not mark Timetable commercially available.
10. No Generate button that claims completion.

## Default availability policy

Absence of teacher availability records = unconstrained until administrators configure hard unavailability. Documented in readiness and UI.

## Generation input contract (schema `ed2-07b.1`)

Keys: schema_version, correlation_id, built_at, calendar_id, calendar_revision, context, teaching_days, teaching_intervals, classes, effective_subjects, lesson_requirements, eligible_teachers, teacher_availability, facilities, fixed_allocations, hard_constraints, soft_constraints, constraint_priorities, validation, readiness.

PII minimized — no student names, guardians, finance, credentials.

## Capabilities::Matrix

Synced: `timetable.configure`, `timetable.generate` (generate not operational; snapshot inputs only).

## Final verification fix

Campus selects on calendars/rooms use `display_name` (was invalid `order(:name)`).

## Generation engine

**Hybrid recommendation recorded** (Ruby heuristic + backtracking Phase A; optional CP-SAT Phase B). Still **owner approval required** before ED2-07C. `ready_for_generation_request?` remains false. See `ED2_TIMETABLE_GENERATION_ENGINE_DECISION.md`.

Final suite (with ED2-07P): **498 / 5062 / 0 / 0 / 0**. See `ED2-07P-B_CONSOLIDATED_REPORT.md`.

## Tests

- `test/services/timetable/configuration_readiness_test.rb`
- `test/integration/workspace/timetable_configuration_test.rb`
- Existing `foundation_test.rb` retained

## Owner review URLs

- `/workspace/timetable`
- `/workspace/timetable/calendars`
- Calendar show readiness / periods / requirements / availability / constraints
- `/workspace/timetable/rooms`

Requires Timetable entitlement or `EDUSENTRIX_TIMETABLE_CONFIG_TEST_BYPASS=1` for local verification without creating production-like paid subscriptions.
