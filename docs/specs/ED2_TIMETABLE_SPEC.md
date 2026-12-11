# ED2 — Timetable solution specification

**Status:** ED2-07A foundation · S-01 standalone · **not operational / not purchasable**

## Standalone adoption

A school may use Free Core + Timetable only. Finance, Academics (assessment), Teaching, Attendance, and Connect are **not** required.

Minimum prerequisites:

- Organisation, school, campus (as needed)
- Academic year (+ optional academic period context)
- Class sections
- Subjects / effective offerings
- Staff members (teachers)
- Teaching assignments preferred but not strictly mandatory for empty-grid configuration

**Student imports are not required** to generate class timetables.

## Capabilities (target)

1. Scheduling readiness review  
2. Teaching days and daily periods (distinct from academic terms)  
3. Class/subject lesson requirements  
4. Teacher availability and workload  
5. Hard/soft constraints  
6. Intelligent generation (subsequent checkpoint)  
7. Conflict review and manual adjustment with re-validation  
8. Versioned publish (draft never auto-publishes)  
9. Class/teacher/campus/room views; print/PDF export  
10. Authorized schedule-change notifications via Communications (no live send here)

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
