# Academic Setup Modal Redo — Completion

**Date:** 2026-12-09  
**Status:** Implemented — ready for owner review  
**Baseline:** ED2-04-H1 shell; V1 modal workflows; Rails `Ui::Dialog` / `Ui::Drawer`

## Delivered

| Area | Change |
|---|---|
| Shared shell | `Workspace::ModalWizardComponent`, suggestion partial, modal wizard CSS |
| Academic years | Create wizard in dialog on directory; period add/edit dialogs; lifecycle actions (current / complete / archive) |
| Education levels | Configure + custom level dialogs; templates never auto-activate |
| Classes | Bulk create dialog (3-step turbo frame); add-class dialog |
| Subjects | Curriculum setup + add-subject dialogs; offerings drawer |
| Teacher assignment | 3-step class dialog (subjects → teachers → review) via `TeachingAssigner`; staff assign dialog |
| Fake data | `Demo::SharedRecordsSeeder` disabled; `CONFIRM=yes bin/rails demo:purge_operational` ran on development DB |
| Illustrations | Application-only empties; no `marketing/illustrations` in workspace views |

## Fake-data purge evidence (development)

| Metric | Before | After |
|---|---:|---:|
| Academic years | 5 | 0 |
| Periods | 15 | 0 |
| Education levels | 90 | 0 |
| Classes | 5 | 0 |
| Subjects / offerings | 5 / 5 | 0 / 0 |
| Students / guardians / staff | 10 / 5 / 5 | 0 / 0 / 0 |
| Enrolments / assignments | 10 / 5 | 0 / 0 |

Preserved: 6 schools, 16 users, 16 memberships, 6 campuses, entitlements, invitations, marketing enquiries.

## Verification

- Full suite: **249 runs, 1198 assertions, 0 failures**
- Brakeman: **0 warnings**
- Design tokens: OK
- Screenshots: `docs/reports/screenshots/ed2-04-modals/`

## Review URLs (`http://127.0.0.1:3000`)

Dev Lab → Ama School Owner, then:

- `/workspace/academic_years` — empty + Create dialog  
- `/workspace/education_levels` — Configure / Add custom dialogs  
- `/workspace/class_sections` — Bulk / Add dialogs  
- `/workspace/subjects` — Curriculum / Add dialogs  

## Not started

- ED2-04H  
- Commit / push / deploy / live SMS  

**Recommendation:** Owner visual review of modal academic setup on empty schools, then authorize next checkpoint.
