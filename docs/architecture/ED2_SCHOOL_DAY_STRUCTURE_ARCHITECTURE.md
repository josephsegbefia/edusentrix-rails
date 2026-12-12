> **SUPERSEDED — ED2-07B+ RESET (2026-12-11)**  
> Owner authorized complete removal of the previous School Day implementation.  
> This document is historical only. It is **not** a requirement for any replacement feature.  
> Replacement School Day work requires a separate owner-approved specification.  
> See `docs/reports/ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`.

# ED2 — School Day Structure architecture

**Checkpoint:** ED2-07B+  
**Code roots:** `app/models/school_day/*`, `app/services/school_day/*`, `app/controllers/workspace/school_day/*`

## Relationship to Timetable (ED2-07A/B)

| Retained | Extended | Not duplicated |
|---|---|---|
| `timetable_calendars`, time slots, lesson requirements | Optional FK `timetable_calendars.school_day_structure_id` | Second period-grid domain |
| Generation input builder | Schema `ed2-07bp.1` adds `school_day_structures` payload | Label-inferred teaching rules |
| Configuration readiness | `school_day_check` consumes EffectiveResolver | Fake lesson rows for assembly/break |

Canonical day design lives in Core. Timetable calendars may link a default structure and always resolve class/day effective revisions for generation.

### Disposition vs early preflight notes

An early read-only preflight ([Thoroughness: very thorough.](c7c05c5e-0c29-4734-bb22-a33083d0d74d)) correctly recommended Core as SoT and warned against a V1-style dual schedule stack. That checkpoint finished afterwards: migration is in `schema.rb`, routes/UI/tests exist, Calendar FK is wired, and readiness/snapshots consume `SchoolDay::EffectiveResolver`.

**TimeSlot projection:** ED2-07B+ does **not** auto-materialize `Timetable::TimeSlot` rows from approved activities. Generation input `ed2-07bp.1` carries normalized intervals from approved school-day revisions directly. Calendar time slots remain a Timetable configuration surface for transitional/manual calendars; they must not become a second designer. Optional structure→slot sync (or structure-bound lock of manual slot edits) is deferred to ED2-07C/D with an explicit no-drift policy — not required for 07B+ stop.

**R1 (guided integrity):** Operating-window errors block guided advancement and generation. Guided answers survive generation. Candidate selection requires a matching answers fingerprint. See `docs/reports/ED2-07B-PLUS-R1_CONSOLIDATED_REPORT.md`.

## Domain model

```
Structure 1—* Revision 1—* Activity
Structure 1—* Assignment → campus | education_level | class_section | shift | school
School 1—* DateException → optional Structure
Template (system|institution) → blueprint JSON
GuidedSession → answers, candidates, optional Structure
InsightDismissal → revision + insight_code
```

### Precedence (assignments)

Higher `specificity_score` wins when unique:

- class_section (50) > shift (35) > education_level (30) > campus (20) > school (10)
- weekday-specific assignment adds +5
- `priority` may break ties only when scores differ after priority; equal top scores → Ambiguity

### Revisions

Approving a structure revision does **not** mutate published timetable allocations. Future generation snapshots store exact `revision_id` values. Archived revisions remain queryable.

### Migration disposition (ED2-07B calendars)

Existing calendars and periods remain valid. School day tables are additive. No invented arrival/assembly/dismissal times for owner schools. Incomplete mappings should be marked for review when linking (not auto-filled).

## Operating windows (ED2-07B+ refinement)

Canonical resolver: `SchoolDay::OperatingWindow`.

| Window | Meaning | Defaults |
|---|---|---|
| Premises | When the school site is open | Required `opens_at_local` / `closes_at_local` |
| Student presence | Arrival from → dismissal until | Inherits activities/premises when not customized |
| Scheduled activities | Formal school activities (assembly, lessons, breaks, meals, …) | Inherits premises when not customized |
| Arrival deadline | Optional expected arrival | **Unknown when blank** — never invented |

Lesson placement and teaching capacity use the **scheduled activity** window, not premises buffers. Arrival/dismissal activity rows represent the same outer windows and must not double-count capacity (`ArrivalDismissalReconciler`).

Hours assistance: `SchoolDay::HoursAdvisor` (Core, no LLM). Confirmed opens/closes are preserved; applying a suggestion is explicit.

Generation snapshot `ed2-07bp.1` may include additive `operating_windows` on effective structure entries without changing existing key meanings.

## Planning engine

`SchoolDay::PlanningEngine`:

1. Resolve scheduled activity window via `OperatingWindow`
2. Subtract fixed activities → contiguous free intervals
3. Place requested periods into contiguous intervals only
4. Mark leftover gaps as `unallocated`
5. Validate overlaps / window bounds
6. Return bounded candidates with metrics and explanations

Aggregate free minutes never prove feasibility of a long contiguous lesson.

## Hybrid solver requirements (ED2-07C — not implemented here)

- Ruby solver first; optional CP-SAT later
- Shared contract from `ed2-07bp.1` (+ future compatible versions)
- Independent validator
- Respect operating windows, teaching intervals, protected blocks, day/level/class/campus/shift structures, fixed anchors
- No ordinary lessons in protected intervals; double lessons must not span protected breaks
- Cross-context conflicts use normalized clock intervals, not period numbers (Primary P2 vs JHS P2 may overlap)

## Cross-context time integrity

Shared teachers/rooms across different structures must compare absolute local intervals in the school timezone. Configured campus travel/transition constraints must be respected when present. Instantaneous multi-campus movement must not be assumed.

## Published timetable (future)

Arrival, assembly, breaks, meals, special activities and dismissal come from approved structure activities — not fabricated subject lessons. Resource commitments for designated activities are explicit configuration.

## Authorization

Permissions in `Authorization::PermissionCatalogue` / `RoleCatalogue` / `Capabilities::Matrix`:

- `school_day.structures.read|manage`
- `school_day.templates.manage`
- `school_day.assignments.manage`
- `school_day.revisions.approve`
- `school_day.insights.read`

Tenant and campus isolation via school-scoped queries and Gate checks.

## R2-C week lifecycle and interaction contract

The adaptive session is a draft workspace, not an operational scheduling source.
`WeekSetup::Routine` composes both read-only previews and persisted draft answers.
Previews never confirm or save answers. Debounced draft saves preserve the current
question; Continue confirms and advances. Session row locks and an explicit
`week_revision` reject concurrent writes. JSON fingerprints recursively sort keys
so a PostgreSQL JSONB round trip cannot invalidate unchanged results.

`WeekSetup::StructureBatch` creates canonical Structure/Revision/Activity drafts in
one transaction, records an idempotency manifest in existing session metadata, and
binds separate explicit batch approval to exact week and draft contents. Changes
invalidate that manifest. Revised drafts preserve previously approved revisions
until explicit approval. No assignment or TimeSlot is created by either action.
A bounded session Undo history restores answers and recomputes validation.

Intended campus, education levels, classes, shift key and weekdays are retained in
revision planning inputs. Week days use ISO 1–7; canonical assignments and Timetable
use Ruby 0–6, so Sunday maps explicitly to 0. Assignment records validate all
institution references; effective resolution also checks optional scope dimensions.
The assignment UI serializes conflict checks on the school row.

### Snapshot `ed2-07bp.2`

The builder continues accepting historical `.1` contracts. New snapshots add
`period_unit`, `period_units`, `original_periods`, `double_period`,
`instructional_minutes`, `internal_transition_minutes` and
`transition_after_minutes` to canonical intervals. A combined structural block's
wall-clock duration can include an internal transition; instructional minutes
exclude it. Exact original units make splitting lossless. Consumers must respect
both unit intervals and reserved transitions, rather than treating the block's
entire envelope as instruction. Historical snapshots are never rewritten.

`Timetable::SchoolDayInputs` resolves every configured class/day against approved
structures. Missing or ambiguous coverage blocks readiness. Canonical intervals
are used even if editable legacy TimeSlots also exist. The builder carries these
intervals directly; it never projects them into TimeSlot records. Full Timetable
generation remains outside this checkpoint.
