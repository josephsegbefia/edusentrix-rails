# ED2 — Timetable domain architecture

**Checkpoint:** ED2-07A  
**Status:** Foundation implemented · Timetable **not** operational or purchasable

## Boundary

Academic periods (terms/semesters) ≠ daily timetable time slots ≠ future School Day foundation (previous `SchoolDay::*` implementation removed by ED2-07B+ RESET).

Timetable calendars no longer reference `school_day_structure_id`. Readiness reports school-day foundation as missing (required) so generation/snapshot readiness stays truthful until a replacement foundation is authorized. Calendar `time_slots` remain the transitional teaching-period surface.  
Timetable consumes Core institutional/academic records; it does not duplicate teachers, classes, subjects, or schools.

## Core models

| Model | Role |
|-------|------|
| `Timetable::Calendar` | School/year scheduling calendar + teaching days |
| `Timetable::TimeSlot` | Daily periods (teaching/break/assembly) |
| `Timetable::Room` | Optional facilities |
| `Timetable::LessonRequirement` | Class×subject lessons/week demand |
| `Timetable::TeacherAvailability` | Availability windows |
| `Timetable::ConstraintRule` | Per-school hard/soft rule activation (cannot downgrade hard→soft) |
| `Timetable::Version` | Draft/validated/published/superseded snapshots |
| `Timetable::Allocation` | Lesson placement in a version |
| `Timetable::Conflict` | Detected hard/soft conflicts |
| `Timetable::GenerationRequest` | Future async generation job contract |

## Effective offerings

`Academics::EffectiveSubjectOfferings` deduplicates level-wide and class-specific `SubjectOffering` rows per subject (class-specific wins). Archived excluded. Student imports are **not** a scheduling prerequisite.

## Invariants

- Institutional ancestry on all scheduling rows
- Unique class allocation per version/day/time slot
- Teaching allocations only on teaching slots
- Hard conflicts block publish; drafts never auto-publish
- Generation failure must not destroy a published version (contract for later engine)

## Authorization

Permissions: `timetable.configure|draft.manage|generate|publish|export|read`.  
Entitlement required for timetable domain permissions; entitlement alone does not grant generate/publish to teachers.
