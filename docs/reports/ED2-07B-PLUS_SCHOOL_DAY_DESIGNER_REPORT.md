> **SUPERSEDED — ED2-07B+ RESET (2026-12-11)**  
> Owner authorized complete removal of the previous School Day implementation.  
> This document is historical only. It is **not** a requirement for any replacement feature.  
> Replacement School Day work requires a separate owner-approved specification.  
> See `docs/reports/ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`.

# ED2-07B+ — Intelligent School Day Designer completion report

> **R1 hardening (2026-12-11):** see `docs/reports/ED2-07B-PLUS-R1_CONSOLIDATED_REPORT.md` for SDD-001–008 dispositions, generation recovery, and owner session `718c9214-0886-40ce-998c-7d3530ad061e`.

**Status:** Implemented for owner review · **STOP before ED2-07C / ED2-07D**  
**Date:** 2026-12-11  
**Commit:** not created (owner instruction)

**Operating-hours refinement:** see `docs/acceptance/ED2-07B-PLUS/OPERATING_HOURS_REFINEMENT.md` (canonical windows, Step 2 assist/timeline, additive revision columns, snapshot-compatible `operating_windows`).

---

## Executive verdict

Canonical Core School Day Structures, guided deterministic planning, visual designer, templates, insights, Timetable readiness consumption and generation contract `ed2-07bp.1` are implemented and verified in the isolated test environment. Operating-hours refinement extends Step 2 without reverting the owner redesign.

**Resume manual acceptance at Step 2 — Operating Hours.** Do not begin ED2-07C/D until that review completes.

---

## 1. V1 feature inventory (read-only)

From `edusentrix-web-nextjs` Timetable / operational day exploration (prior ED2-07A/B + this checkpoint):

- Manual period grids; class-embedded schedules
- Teaching days / breaks / assembly-like slots as period kinds
- Conflict detection by interval overlap (no auto-solver)
- Draft → publish versioning
- No production CP-SAT; AI coach advisory only

V1 did not provide a first-class multi-scope School Day Designer with allocation policies distinct from labels.

## 2. Existing V2 configuration assessment

**Retained:** `timetable_calendars`, time slots, lesson requirements, constraint registry, configuration readiness, immutable snapshots.

**Gap before 07B+:** Period configuration lived primarily on Timetable calendars; insufficient canonical Core day structure, guided planning, fixed-anchor editing, scope inheritance or generation payload with approved revision IDs.

Preflight inventory ([Thoroughness: very thorough.](c7c05c5e-0c29-4734-bb22-a33083d0d74d)) predated completion; its “scaffold unwired” findings are obsolete. Structure→`TimeSlot` projection remains intentionally deferred (see architecture disposition) so Core activities and Timetable slots do not silently diverge.

## 3. Retained / extended / replaced

| Area | Disposition |
|---|---|
| Timetable calendars & slots | Retained; optional `school_day_structure_id` FK |
| School day domain | **New** Core canonical model (not a second Timetable clone) |
| Generation schema | Extended `ed2-07b.1` → `ed2-07bp.1` (compatible) |
| Ghana hardcoded day defaults as universal | Rejected — illustrative templates only |

## 4. Data migration disposition

- Additive migration `db/migrate/20261211040000_ed2_07b_plus_school_day_structures.rb`
- **Test DB:** migrated
- **Owner development DB:** **not migrated** (no-fake-data / owner-managed process)
- No invented arrival/assembly/dismissal for existing schools
- No operational structures seeded into owner DB
- System illustrative templates may seed in `Rails.env.local?` via `SystemTemplates.ensure_seeded!` only when tables exist

## 5. Canonical structure model

`SchoolDay::Structure` → `Revision` → `Activity`  
`Assignment` (school/campus/level/class/shift) · `DateException` · `Template` · `GuidedSession` · `InsightDismissal`

Allocation policies: `ordinary_teaching` | `protected_non_teaching` | `designated_restricted` | `fixed_scheduled` | `unallocated`

## 6–9. Guided setup / questionnaire / planning / candidates

- Paths: guided · templates · from scratch → same draft revision
- Adaptive steps; nap only when early childhood selected; unknowns ≠ facts
- `PlanningEngine` places periods into **contiguous** free intervals; aggregate minutes never prove long lessons
- Bounded alternatives (`MAX_CANDIDATES=12`) with metrics, explanations, assumptions

## 10–11. Visual designer & fixed anchors

- Designer timeline + duration forms + bulk period builder (confirm replace)
- Insights panel; JSON advanced editor with server validation
- `FlexibleRecalculator` preserve-fixed-anchors mode returns remedies on conflict

## 12–15. Templates / weekly / resolver / revisions / exceptions

- Illustrative system templates (primary, Friday, early childhood, morning shift, …)
- Weekly overview by structure assignments
- `EffectiveResolver` with Ambiguity on equal specificity
- Draft → validated → approved → archived; approving does not mutate published timetables
- Date-exception contract present; full exam scheduling deferred

## 16–17. Insights & Core vs Timetable

- Deterministic `Insights` + dismissals (optional recommendations only)
- Core: design, guided, templates, structural validation
- Timetable: feasibility/generation/publication (not activated)

## 18–19. Generation contract & hybrid solver

- Schema **`ed2-07bp.1`**; compatible with `ed2-07b.1`
- Payload includes revision IDs, teaching/protected/designated/unallocated/fixed/transition intervals, timezone, exceptions note
- Owner-approved hybrid Ruby + optional CP-SAT recorded; **solver not implemented**

## 20. ED2-07P/B verification gaps

| Gap | Disposition |
|---|---|
| Staff invitation / verified linking | Architecture retained; no invitations created in owner DB (no-fake-data). Isolated invitation tests remain in prior suites. |
| Timetable calendar creation + persistence | Covered by Timetable configuration tests (isolated). |
| School day workflows | New integration + scenario tests (this checkpoint). |

## 21. Browser workflows

Executable HTTP integration workflows verified (guided → candidates → draft; designer create/approve; tenancy).  
Owner Chrome visual walkthrough **blocked until** `bin/rails db:migrate` on development DB. Capture targets listed in `docs/acceptance/ED2-07B-PLUS/VERIFICATION_NOTES.md`.

## 22. Performance

Planning engine sample (3 durations × 3 period counts, fixed lunch): **~3 ms**, **9 candidates**.

## 23. Full test totals

| Metric | Result |
|---|---|
| Runs | **527** |
| Assertions | **5176** |
| Failures | **0** |
| Errors | **0** |
| Skips | **0** |

School-day focused: 27 runs / 93 assertions (services + integration) before full suite merge.

## 24. Security verification

| Gate | Result |
|---|---|
| Brakeman | **0** warnings (guided `permit!` replaced with explicit permit list) |
| bundler-audit | ViewComponent GHSA advisory **retained/tracked** (existing; not newly introduced) |
| Asset compile | Verified (precompile exercised; tracked `public/assets` restored) |
| Design tokens | `design_tokens.generated.css` present |

## 25. No-fake-data compliance

| Check | Status |
|---|---|
| Test School / academic fabric / staff / guardians | Untouched in owner DB |
| School day operational rows in owner DB | **None created** |
| Development migration | **Not applied** |
| System templates | Code-only definitions; local ensure_seeded only when schema present |

## 26. Owner review URLs

After development migrate:

- `/workspace/school_day/structures`
- `/workspace/school_day/guided_sessions/new`
- `/workspace/school_day/templates`
- `/workspace/timetable` (links to Core school day structures)

## 27. Outstanding decisions / limitations

- Owner must approve development migration before live designer review
- Overnight schedules unsupported
- Full examination scheduling deferred
- Drag-and-drop optional (forms/keyboard primary)
- PDF/photo import deferred
- Leo / live AI deferred
- Timetable not commercially available; no prices published
- Guardian invitation policy remains an open owner decision (prior register)

## 28. GO / NO-GO

| Next | Verdict |
|---|---|
| **ED2-07C** (Ruby solver + shared contract) | **GO** after owner acceptance of 07B+ |
| **ED2-07D** (editor / publication) | **GO** after owner acceptance; depends on 07C inputs |
| Finance / live AI / payments / deploy | **NO-GO** (unchanged stop conditions) |

---

## Implementation map

| Layer | Paths |
|---|---|
| Migration | `db/migrate/20261211040000_ed2_07b_plus_school_day_structures.rb` |
| Models | `app/models/school_day/*` |
| Services | `app/services/school_day/*` |
| Controllers/views | `app/controllers/workspace/school_day/*`, `app/views/workspace/school_day/*` |
| Timetable integration | `GenerationInputBuilder`, `ConfigurationReadiness`, calendar FK |
| Auth | `PermissionCatalogue`, `RoleCatalogue`, `Capabilities::Matrix`, nav registry |
| Specs | `docs/specs/ED2_SCHOOL_DAY_DESIGNER_SPEC.md` |
| Architecture | `docs/architecture/ED2_SCHOOL_DAY_STRUCTURE_ARCHITECTURE.md` |
| Acceptance | `docs/acceptance/ED2-07B-PLUS/` |

## Status legend used above

- **Implemented / verified:** covered by code + automated tests
- **Deferred:** solver, publication, Leo, PDF import, exam product
- **Blocked for owner browser:** development schema migration
