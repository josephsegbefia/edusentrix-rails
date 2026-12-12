# ED2-07P — Persona Workspace Foundation Report

**Date:** 2026-12-11  
**Disposition:** Local implementation complete for owner review  
**No commit / push / deploy performed**

## Prerequisites

- ED2-06J commercial integrity gate: accepted (GO for Timetable foundation; prices unpublished; live payments NO-GO).
- ED2-07A Timetable foundation: implemented and verified.

## Implemented

1. `Workspace::Persona` presentation resolver (not authorization).
2. Permission catalogue extensions for teaching.*, family.children.read, timetable.availability/workload/facilities/rules.manage.
3. Role catalogue updates — teachers gain Core teaching/notifications; admins still lack subscription.manage and roles.assign.
4. Teacher workspace: My classes / subjects / students / profile.
5. Owner vs administrator dashboard emphasis (operations vs ownership/commercial).
6. Staff account access states on staff profile; invite/link via existing invitation architecture.
7. Context switching clears institutional Current + flash; account menu switch + family link.
8. Family workspace foundation at `/family` with **fail-closed** portal policy.
9. Adaptive navigation for teacher-primary memberships.

## Guardian portal

**SECURITY-BLOCKED** for product-wide activation. Isolated verified relationships (`portal_access_authorized`) supported for testing only. Live guardian onboarding verification was **not** claimed.

## Free Core

Teacher and parent Core experiences do not require paid solutions. Teachers do not see Solutions browse CTAs. Administrators may discover solutions without purchase authority.

## Capabilities::Matrix

Synced: `core.teaching.assignments`, `core.teaching.roster`, `core.family.children`.

## Final verification fixes

- Institutional context picker chrome for multi-membership users.
- Guardian-primary switch / post-auth destination → `family_root_path`.

## Tests (focused)

- `test/services/workspace/persona_test.rb`
- `test/services/family/access_policy_test.rb`
- `test/integration/workspace/teaching_access_test.rb`
- Guardian switch assertion in `test/integration/workspace_authorization_test.rb`

Final suite (with ED2-07B): **498 / 5062 / 0 / 0 / 0**. See `ED2-07P-B_CONSOLIDATED_REPORT.md`.

## Owner review URLs

- `/workspace` (owner / admin / teacher contexts)
- `/workspace/teaching/classes`
- `/workspace/teaching/subjects`
- `/workspace/teaching/students`
- `/workspace/teaching/profile`
- `/family`
- `/institutional_context`
- Staff show invite states under `/workspace/staff_members/:id`

## Not started (stop condition)

- ED2-07C solver
- ED2-08 Finance
- Child accounts
- Live SMS/email
- Commit/push/deploy
