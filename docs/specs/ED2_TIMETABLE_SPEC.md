# ED2 — Timetable solution specification

**Status:** ED2-07B configuration preserved · previous ED2-07B+ School Day implementation **removed (RESET)** · S-01 standalone · **not operational / not purchasable** (generation deferred until a new School Day foundation + ED2-07C)

## Standalone adoption

A school may use Free Core + Timetable only. Finance, Academics (assessment), Teaching, Attendance, and Connect are **not** required.

Free Core previously included a School Day Designer; that implementation was removed by owner decision (ED2-07B+ RESET). A replacement School Day foundation will be designed separately. Timetable must not invent competing day architecture or fabricated opening hours / periods.

Minimum prerequisites:

- Organisation, school, campus (as needed)
- Academic year (+ optional academic period context)
- Class sections
- Subjects / effective offerings
- Staff members (teachers)
- Teaching assignments preferred but not strictly mandatory for empty-grid configuration
- School day foundation — **not currently available** (required for truthful generation readiness after RESET)

**Student imports are not required** to generate class timetables.

**Generation input schema:** `ed2-07b.3` (compatible readers may still interpret historical `ed2-07b.1` / `ed2-07bp.*` snapshots; new snapshots omit `school_day_structures`).

## Capabilities (target)

1. Scheduling readiness review  
2. Teaching days and daily periods (distinct from academic terms) — **consumes Core Daily Schedules ordinary periods / flexible windows**  
3. Class/subject lesson requirements (including weekly period units and preferred/mandatory single/double/triple arrangements)  
4. Teacher availability and workload  
5. Hard/soft constraints  
6. Intelligent generation (subsequent checkpoint)  
7. Conflict review and manual adjustment with re-validation  
8. Versioned publish (draft never auto-publishes)  
9. Class/teacher/campus/room views; print/PDF export  
10. Authorized schedule-change notifications via Communications (no live send here)

### Extended subject lessons (owner-approved ED2-07S-R2-H2)

**Daily Schedules (Free Core)** defines ordinary teaching opportunities and protected activities. It does **not** create structural double/triple periods.

**Timetable** allocates subjects across one or more consecutive ordinary period units **per class**:

- Structured: single-, double-, and triple-period subject lessons; extended sessions; variable ordinary period lengths; mandatory vs preferred arrangements.
- Flexible: subject-specific durations in minutes within approved teaching windows; required minimum transitions.

A double Mathematics lesson for Primary 1 during Periods 1–2 must not force the same arrangement on Primary 2 or Primary 3 following the same Daily Schedules routine.

Instructional minutes (e.g. 80) are distinct from occupied clock span when a transition sits between the units (e.g. 85). Transition reclaim policy remains a future owner decision; until approved, preserve confirmed Core transitions and do not silently convert them into instructional time.

## AI boundary

Optional Intelligence assistance for requirement entry later — **never** silently publishes.

## Data ownership

Timetable owns calendars, slots, requirements, versions, allocations, conflicts, generation requests.  
Consumes Core people/structure and effective offerings.

## Authorization

| Permission | Intent |
|------------|--------|
| `timetable.configure` | Calendars, periods, requirements, availability |
| `timetable.draft.manage` | Manual edits, conflict resolution |
| `timetable.generate` | Request generation |
| `timetable.publish` | Publish validated versions |
| `timetable.export` | Export/print |
| `timetable.read` | View published |

Entitlement ≠ permission. Teachers may read without generate/publish.

## Acceptance (solution-level; not claimed in 07A)

- Cannot publish with hard conflicts  
- Timetable-only onboarding never forces fee/admissions wizards  
- Version history retained on deactivation  
- Effective offerings never double-schedule the same subject due to level+class rows  

## Implementation roadmap

| Slice | Scope |
|-------|--------|
| **ED2-07A** | Domain, constraints registry, readiness, offerings resolver, generation decision, docs/tests |
| ED2-07B | Configuration UX + persistence workflows |
| ED2-07C | Generation engine Phase A + Task Centre |
| ED2-07D | Manual editor, conflict UX, publish |
| ED2-07E | Views, export, notifications hooks, pilot acceptance |
