# ED2-07S — Unified Scheduling Architecture

**Status:** Approved (ED2-07S-01) — foundation implemented (ED2-07S-02); owner DB migrate pending  
**Date:** 2026-12-11  
**Source of truth:** Current repository (post ED2-07B+ RESET + ED2-07S-02)  
**Do not restore:** Removed School Day implementation  
**Foundation report:** `docs/reports/ED2-07S-02_FOUNDATION_REPORT.md`

---

## 1. Architecture findings

### Pre-S-02 baseline (ED2-07S-01 discovery — historical)

Before ED2-07S-02, allocations required `time_slot_id` and conflict detection grouped by slot id.

### Post-S-02 — **implemented**

`Timetable::Allocation`:

- Authoritative `starts_at_local` / `ends_at_local` / `duration_minutes`
- `belongs_to :time_slot, optional: true`
- Structured placements may retain slot reference with clock-time consistency

`Timetable::ConflictDetector`:

- Half-open actual-time overlap on teacher / class / room
- Different period identifiers cannot bypass clock-time detection

```ruby
# Conceptual: overlaps by day + resource + [start, end)
Scheduling::TimeMath.overlaps?(a.starts_at_local, a.ends_at_local, b.starts_at_local, b.ends_at_local)
```

Overlapping clock times on different period identifiers **are** detected. Flexible allocations without TimeSlots are supported.

### TimeSlot catalogue (evolved)

`Timetable::TimeSlot` remains calendar-scoped with optional `weekdays`, `scheduling_routine_id`, and `source` (`manual` | `derived_from_routine`). Core routines are the authority for named day patterns; TimeSlots are not auto-projected.

### Integrity gaps — S-02 disposition

| Finding | S-02 status |
|---------|-------------|
| Duration vs start/end | **Enforced** on TimeSlot and Allocation |
| Protected overlaps | **Implemented** via interval conflicts + Core protected intervals |
| Differing weekday routines | **Supported** via routine assignments (not identical-day multiplication as SoT) |
| School Day readiness hard miss | **Replaced** by `scheduling_foundation` + approach-aware periods check |
| Timezone fallback | **Uses school.timezone**; flags `timezone_missing` when absent |

### Snapshot

- New contract: **`ed2-07s.1`**
- Legacy snapshots remain readable; `school_day_structures` still omitted
- Includes effective routines, flexible windows, protected activities, structural doubles, transitions
- Generation: `ready_for_generation_request?` → **false** (solver not implemented)

### Hybrid solver decision

Owner-approved Ruby + optional CP-SAT remains; **not** reopened. Not implemented here.

---

## 2. Recommended direction (executive)

Build **one time-based scheduling foundation**:

1. **Core** owns optional named **day routines** and classified intervals (operating truth).
2. **Timetable allocations always store actual start/end** (scheduling truth).
3. **Structured period references are optional** (presentation + discrete generation).
4. **Conflict detection is interval-based** within tenant + version (+ dated scope later).
5. **Do not** revive the removed School Day schema or wizard as-is.

---

## 3. Conceptual ownership (not eight model families)

| Responsibility | Owner | Durable store |
|----------------|-------|---------------|
| Premises / presence / teaching windows | Core | Routine + school defaults |
| Reusable daily routines | Core | `scheduling_routines` + intervals |
| Teaching availability / protected times | Core | Classified intervals |
| Academic requirements | Timetable | Existing `LessonRequirement` |
| Teacher/room availability | Timetable | Existing models (evolve as needed) |
| Actual allocations | Timetable | Evolved `Allocation` with clock times |
| Published history | Timetable | `Version` + immutable snapshots |

Avoid independently editable copies of the same period boundaries. Routine change → new effective version / future schedules; **never** mutate published allocation clock times.

---

## 4. Proposed Core data model (minimal)

Prefer **three** new relational tables + one draft session table. No return to the oversized removed design.

### `scheduling_routines`

Reusable named day structure (Core).

| Attribute | Notes |
|-----------|-------|
| organisation_id, school_id | Tenant |
| name | User-facing |
| status | `draft` / `ready` / `active` / `superseded` / `archived` |
| approach | `structured` / `flexible` / `mixed_segment` |
| timezone | Snapshot of school TZ at confirm |
| opens/closes, teaching window fields | HH:MM local |
| metadata | Provenance, metrics cache (non-authoritative) |

### `scheduling_routine_intervals`

Classified intervals for a routine (ordered).

| Attribute | Notes |
|-----------|-------|
| routine_id | Parent |
| classification | Explicit enum — **not** derived from label (`ordinary_teaching`, `protected_non_teaching`, `break`, `meal`, `transition`, `arrival`, `dismissal`, `unallocated`, …) |
| label | Display name |
| starts_at_local, ends_at_local | Confirmed clock times when known |
| duration_minutes | Must equal end−start when both known (DB check or validated write) |
| placement_rule | `fixed` / `relative_after_period` / `flexible_window` / `unknown` |
| placement_payload | e.g. `{ after_unit: 3 }` |
| period_unit | Ordinary unit index when structured teaching |
| merged_block | Historical / Timetable occupancy metadata only — **Core Daily Schedules no longer writes structural doubles** (ED2-07S-R2-H2). Extended subject lessons belong to Timetable. |
| position | Sort order |
| provenance | confirmed/derived/suggested |

### `scheduling_routine_assignments`

Applicability without ambiguous overlap.

| Attribute | Notes |
|-----------|-------|
| routine_id | |
| organisation_id, school_id | |
| campus_id, education_level_id, class_section_id, shift_key | Optional filters |
| weekdays | int[] 0–6 |
| effective_from, effective_to | Dates nullable |
| priority | Explicit precedence |

**Conflict rule:** Within the same school and overlapping effective dates, two assignments that both match the same (campus?, level?, class?, shift?, weekday) at the same priority are **invalid**. More specific match wins (class > level > campus > school). Unresolved ties block confirmation.

### `scheduling_setup_sessions`

Guided draft only (JSON answers + orchestrator metadata). Not operational SoT.

---

## 5. Timetable model changes

### Evolve `Timetable::Allocation` (required)

| Change | Detail |
|--------|--------|
| Add `starts_at_local`, `ends_at_local` | **Authoritative** clock times (HH:MM) |
| Add `duration_minutes` | Constrained equal to end−start |
| Make `time_slot_id` **nullable** | Required only when linked to structured catalog |
| Consistency | If `time_slot_id` present, allocation times **must** match slot times (or explicit override flag — default match) |
| Unique indexes | Replace class+slot uniqueness with exclusion suitable for intervals (see §7) |

Existing rows: backfill start/end/duration **from** linked `time_slot` before nullability.

### Evolve `Timetable::TimeSlot` (retain, narrow role)

**Recommendation: retain and evolve — do not replace with a duplicate model.**

New role: **optional structured period catalog** for a calendar, preferably **generated or linked from active Core routines**, not the universal SoT for school operation.

| Change | Detail |
|--------|--------|
| Add `weekdays` jsonb/int[] | Empty = all calendar teaching days; else subset |
| Optional `scheduling_routine_id` | Link to Core routine when derived |
| Keep start/end/duration | Enforce duration consistency |
| Flexible schools | May have **zero** teaching TimeSlots |

Do **not** create a second calendar per Friday difference — use weekday-scoped slots and/or Core routine assignments.

### ConflictDetector

Replace slot-key grouping with half-open interval overlap on allocation clock times (same day_of_week / same calendar date when dated). Include:

- Teacher / class / room double booking
- Protected Core intervals (query effective routine for class+day)
- Teacher unavailability intervals
- Cross structured↔flexible
- Exclude self when editing
- Version-scoped

Soft travel/transition rules are parameters, not conflated with overlap.

---

## 6. Time representation policy

| Topic | Policy |
|-------|--------|
| Recurring local times | `HH:MM` strings + integer minutes helpers (shared `Scheduling::TimeMath`) |
| School timezone | `school.timezone` required for dated conversion; if missing → **block confirmation/snapshot** with plain message (no silent `Africa/Accra`) |
| Weekdays | 0–6 Sunday–Saturday (match existing Timetable) **or** document 1–7 if Core prefers ISO — **recommend keep 0–6** for Timetable continuity |
| Overnight | **Unsupported in v1** — reject end ≤ start |
| Capacity | Sum of **contiguous eligible teaching intervals** that can fit lesson lengths; never aggregate-only |

---

## 7. Concurrency and integrity

Model validations are necessary but **not sufficient**.

**Recommended practical stack:**

1. Transaction + `SELECT … FOR UPDATE` on version (or advisory lock per `version_id`) when writing allocations.
2. Re-run interval conflict query inside the same transaction.
3. PostgreSQL: consider `btree_gist` + `EXCLUDE` on dated/recurring ranges when dated schedules land; for weekday+HHMM v1, transactional detect is acceptable if consistently applied.
4. Tenant predicates always include `organisation_id` / `school_id`.

Preview endpoints: same authorization as mutate endpoints.

---

## 8. Lifecycle

| Status | User label | Meaning |
|--------|------------|---------|
| draft | Draft | Incomplete / editable setup |
| ready | Ready to use | Passed validation; not yet assigned/active |
| active | In use | Effective assignments present |
| superseded | Replaced | Newer routine took effect |
| archived | Archived | Soft-removed; history intact |

Permanent delete only with zero dependent Timetable versions/allocations referencing derived slots or snapshot IDs. Otherwise archive/replace. Published versions immutable.

---

## 9. Authorization

- School-scoped Core routine CRUD for authorized admins (**free Core**)
- Timetable entitlement gates **allocation/generation/publish** only
- No security through obscurity
- Cross-tenant access rejected

---

## 10. Generation contract (future ED2-07C)

**Next snapshot schema:** `ed2-07s.1`  
**Compatible read:** keep reading `ed2-07b.3` and prior as opaque/historical.

`ed2-07s.1` adds (non-exhaustive):

- `routines[]` with classified intervals and assignments
- `allocations` / candidate slots with **actual** start/end
- `structured_periods[]` optional
- `flexible_windows[]`
- Ordinary period units with actual start/end (Core does **not** pre-combine them)
- Protected intervals and transition requirements
- Explicit timezone (no silent Accra default)
- Readiness split: `manual` / `generation` / `publication`

**Responsibility boundary (owner-approved ED2-07S-R2-H2):** Daily Schedules defines ordinary teaching opportunities and protected activities. Timetable allocates subjects to one or more consecutive ordinary periods (single/double/triple/extended) **per class** without modifying the shared routine. Instructional minutes must be distinguished from occupied clock span when transitions fall inside an extended lesson — precise reclaim policy is a future owner decision; until then preserve confirmed transitions.

**Structured generation:** discrete eligible teaching intervals.  
**Flexible generation:** continuous/windowed search with configured increments and allowed durations (40/45/60/75/90…); **no** universal 15-minute grid; bound problem size — details validated in 07C.  
**Mixed:** **one** shared resource conflict model — never solve separately and merge.

### Readiness redesign

| Tier | Meaning |
|------|---------|
| Manual timetable ready | Can place/validate a lesson against known availability + protections |
| Generation ready | Sufficient verified inputs for scoped auto-generation |
| Publication ready | Version validated + hard conflicts clear + entitlement |

Presence of one routine ≠ generation ready for the whole school.

---

## 11. Migration strategy (do not execute in S-01)

1. Add allocation clock columns; backfill from `time_slots`; then nullify `time_slot_id` constraint.
2. Add duration consistency checks on slots/intervals.
3. Add Core scheduling tables.
4. Add TimeSlot `weekdays` + optional `scheduling_routine_id`.
5. Rewrite ConflictDetector + readiness (remove hard dependency on removed School Day).
6. Bump snapshot writer to `ed2-07s.1` for **new** snapshots only.

Historical snapshots and published allocation times remain unchanged.

---

## 12. Scenario calculation semantics (A)

Teaching window 08:00–14:30; protect 10:00–10:20 and 12:00–12:40; lesson 40; transition 0.

Free intervals: `[08:00–10:00]`, `[10:20–12:00]`, `[12:40–14:30]` → place full 40-min periods only inside each → periods as in product Scenario A; remainders 11:40–12:00 and 14:00–14:30 are free (not transitions).

Relative break after unit 3 with 40-min lessons → 10:00; with 35-min → 09:45. Fixed 10:00 unchanged.

---

## 13. Implementation sequencing

| Checkpoint | Scope |
|------------|-------|
| **ED2-07S-02** | Schema + TimeMath + interval integrity + Allocation clock times + ConflictDetector rewrite + readiness redesign + snapshot `ed2-07s.1` writer (no full UI) |
| **ED2-07S-03** | Core guided School week UX + routine CRUD + visuals + Timetable integration (manual path without periods) |
| **ED2-07S-04** | Integrated functional, visual, security, regression acceptance |

**Grouping:** 02 and 03 may be delivered as one owner-facing release train **only if** schema/integrity land first and UI consumes the same services — do not ship UI against slot-only conflicts. Prefer sequential 02 → 03 gates.

**ED2-07C/D** remain blocked until foundation accepted.
