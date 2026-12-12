> **SUPERSEDED — ED2-07B+ RESET (2026-12-11)**  
> Owner authorized complete removal of the previous School Day implementation.  
> This document is historical only. It is **not** a requirement for any replacement feature.  
> Replacement School Day work requires a separate owner-approved specification.  
> See `docs/reports/ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`.

# ED2 — School Day Designer specification (ED2-07B+)

**Status:** Implemented for owner review (ED2-07B+ R1 hardening applied)  
**Capability:** Free EduSentrix Core (`core.school_day.design`, `core.school_day.insights`)  
**Commercial boundary:** Advanced timetable feasibility, lesson allocation and generation remain Timetable (ED2-07C/D)  
**R1 report:** `docs/reports/ED2-07B-PLUS-R1_CONSOLIDATED_REPORT.md`

## Purpose

Schools define how their day operates. EduSentrix guides setup, validates arrangements and recommends improvements. The institution retains control. Future solvers consume approved structure revisions; they do not invent operating hours or lesson intervals.

## Creation paths

1. Guided intelligent setup (deterministic questionnaire + planning engine)
2. Reusable illustrative or institution templates
3. Design from scratch

All paths produce the same editable draft revision.

## Domain summary

| Concept | Persistence |
|---|---|
| Structure | `school_day_structures` |
| Revision | `school_day_revisions` (draft / validated / approved / archived) |
| Activity block | `school_day_activities` with explicit `allocation_policy` |
| Assignment | `school_day_assignments` (school / campus / level / class / shift) |
| Date exception | `school_day_date_exceptions` |
| Template | `school_day_templates` (system illustrative vs institution) |
| Guided session | `school_day_guided_sessions` |
| Insight dismissal | `school_day_insight_dismissals` |

Allocation policy — not display label — controls scheduling behaviour:

- `ordinary_teaching`
- `protected_non_teaching`
- `designated_restricted`
- `fixed_scheduled`
- `unallocated`

Unallocated time is never silently treated as teaching time.

## Time rules

- School timezone on the revision
- Half-open intervals for overlap detection
- Overnight schedules unsupported (validated)
- Fixed anchors are preserved; conflicts return remedies

## Effective resolution

`SchoolDay::EffectiveResolver` returns one unambiguous approved structure for class/day/context. Equal specificity raises `Ambiguity` (no silent DB-order pick). Class overrides beat lower scopes. Date exceptions override recurring weekly structures; non-teaching dates must not generate ordinary lessons.

## Core vs Timetable

| Free Core | Commercial Timetable |
|---|---|
| Guided design, templates, designer, structural insights | Feasibility across teachers/rooms, generation, publication |
| Structural readiness for day structures | Solver readiness + generation input snapshots |

No Intelligence subscription or LLM is required for ordinary guided design.

## Integration contracts (future consumers)

Shared authorized query services will expose approved structures to Attendance, Teaching, Workforce, Academics, Connect, Konect and Intelligence. School operating hours must not be treated as contractual staff hours unless Workforce configures that separately.

## Leo boundary

Leo may later explain configurations and propose drafts. Deterministic validation and administrator confirmation remain authoritative. No live AI in this checkpoint.

## Guided setup integrity (R1)

- Operating-window **errors** block guided-step advancement, generation and approval paths; drafts may retain invalid values for recovery.
- Findings severity: blocking errors, warnings, recommendations, information.
- Generation never clears guided answers. Results support Edit answers / Return to review / Regenerate.
- Candidate selection is bound to institution, actor, session and `generation_input_revision`; stale results cannot be selected.
- Compulsory activity durations used in planning must be explicit or clearly labeled suggestions.
- Ordinary breaks are distinct from lunch/meals and are included in planning budgets once configured.

## Transition placement policy

1. **Preliminary estimate (teaching step):** `(periods − 1) × transition_minutes` between preferred lessons, before placement.
2. **Constructed arrangement:** transitions apply between consecutive ordinary teaching periods inside the same free interval when no break is inserted at that edge.
3. **Breaks** replace the need for a transition at the teaching→break edge.
4. **Fixed compulsory activities** already separate free intervals; no extra transition is inserted across those anchors.
5. Frontend capacity messaging and backend placement share this policy; aggregate free minutes never prove contiguous feasibility.

## Limitations

- Cross-midnight days unsupported
- Full examination scheduling deferred
- Drag-and-drop optional; keyboard/forms are primary
- PDF/photo import deferred
- Full custom activity catalogue UI and per-break advanced designer remain partially deferred after R1

## R2-C implementation and acceptance contract

See `docs/reports/ED2-07B-PLUS-R2-C_COMPLETION_REPORT.md` and the evidence directory
`docs/acceptance/ED2-07B-PLUS-R2-C/`. Draft autosave and answer confirmation are
separate. Read-only live previews run before Continue, using the same server
composition as final validation. Weekly review explicitly creates drafts, then
separately approves their exact revisions transactionally. Approval does not
assign a routine to a class, campus, level or shift. Assignments remain explicit.
