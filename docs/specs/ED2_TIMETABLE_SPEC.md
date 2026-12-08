# ED2 — Timetable solution specification

**Status:** Proposed · S-01 standalone · TIM

## Standalone adoption

School may activate Timetable with Core people/structure only — **no** Finance, Admissions, or guardian CRM required.

## Capabilities

- Deterministic constraint validation: teacher conflicts, room conflicts, class clashes, availability, workload caps, subject frequency.
- Draft → validate → publish → version; manual edit with re-validation.
- Hard conflicts block publish; soft conflicts warn.
- AI-assisted requirement entry (**optional**, S-12) is **separated** from deterministic scheduling/validation — AI never silently publishes.
- Teacher/class/room views; export; notifications on publish optional via Connect.
- Substitutions = expansion.

## Data ownership

Timetable package owns ScheduleVersion/Slot/Constraint. Consumes Core Period/Class/Teacher/Subject/Room reference data.

## Acceptance

Cannot publish with hard conflicts; Timetable-only onboarding never forces fee/admissions wizards; version history retained on deactivation (read-only optional).
