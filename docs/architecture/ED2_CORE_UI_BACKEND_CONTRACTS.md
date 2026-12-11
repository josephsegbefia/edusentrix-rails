# ED2 — Core UI ↔ backend contracts

**Status:** ED2-04-H4  
**Purpose:** Inventory of audited Core user-facing operations and their canonical backends.

Legend: Auth = Gate permission; Scope = ResourceScope applies to campus memberships when noted.

---

## Dashboard

| Screen | Control | Route | Controller | Service | Auth | Mutation | Tests |
|---|---|---|---|---|---|---|---|
| Workspace home | Stat tiles | `GET /workspace` | `Workspace::Show` / home | `Workspace::DashboardPresenter` | Per-tile manage perms; counts scoped | None | `dashboard_presenter_test` |
| Workspace home | Realtime refresh | Action Cable | `InstitutionStreamChannel` | `Events::RealtimeBroadcaster` | Subscription auth | Soft Turbo refresh | `workspace_realtime_sync_test` |

---

## Institutions

| Screen | Control | Route | Controller | Service | Auth | Notes |
|---|---|---|---|---|---|---|
| Organisation profile | View/update | `/workspace/organisation` | `OrganisationsController` | Experience + org model | `school.settings.manage` + edu-org + org scope | Hidden for independent school UX |
| Schools directory | CRUD | `/workspace/schools` | `SchoolsController` | `Institutions::*` | `school.settings.manage` / `schools.create` | Org-scoped edu-org |
| Campuses directory/profile | CRUD | `/workspace/campuses` | `CampusesController` | `CampusManager` / Directory | `campuses.manage` | ResourceScope campus boundary |

---

## People

| Screen | Control | Route | Controller | Service | Auth | Scope |
|---|---|---|---|---|---|---|
| Students directory | List/export/import | `/workspace/students` | `StudentsController` | `StudentDirectory`, CSV, `ReviewCoordinator` | `people.students.manage`, `exports.run`, `imports.run` | Yes |
| Student register | Wizard | register / register_step / register_complete | `StudentsController` | `StudentRegistrar` | `people.students.manage` | Yes |
| Guardian search | Async Select | `guardian_search` | `StudentsController` | scoped Guardian query | `people.guardians.manage` | Yes |
| Student profile | Enrol/change class/transfer/guardians | member actions | `StudentsController` | `StudentEnrolmentManager`, `GuardianRelationshipManager` | students/guardians manage | Yes |
| Staff directory | List/export/import/assign | `/workspace/staff_members` | `StaffMembersController` | `StaffDirectory`, `TeachingAssigner`, CSV | staff manage + import/export | Yes |
| Guardians | Profile link student | `/workspace/guardians` | `GuardiansController` | `GuardianRelationshipManager` | `people.guardians.manage` | Yes |

---

## Academics

| Screen | Control | Route | Controller | Service | Auth |
|---|---|---|---|---|---|
| Academic years | Wizard / lifecycle | `/workspace/academic_years` | `AcademicYearsController` | `YearCreator`, `AcademicYearLifecycle` | `academics.structure.manage` |
| Periods | Add/edit | `/workspace/academic_periods` | `AcademicPeriodsController` | `PeriodPlanner` | `academics.structure.manage` |
| Classes | Directory/bulk/assign | `/workspace/class_sections` | `ClassSectionsController` | `ClassDirectory`, `BulkClassCreator`, `TeachingAssigner` | structure manage; export needs `exports.run` |
| Subjects | Catalogue/offerings/assign | `/workspace/subjects` | `SubjectsController` | Catalogue/Offerings setup, `TeachingAssigner` | structure manage; export needs `exports.run` |

---

## Imports / exports

| Operation | Preview | Confirm | Job | Auth |
|---|---|---|---|---|
| Students CSV | `ImportReview` staged | `import_review_id` | `Tasks::CsvImportJob` | `imports.run` |
| Staff CSV | same | same | same | `imports.run` |
| Directory exports | n/a | streamed CSV via `Exports::SafeCsv` | optional large-job later | `exports.run` + resource visibility |

---

## Dead / misleading controls (H4 disposition)

| Item | Disposition |
|---|---|
| Guardian picker limited to 20 | Fixed — async search |
| Dashboard counts without auth | Fixed — omit tiles |
| Class/subject export without `exports.run` | Fixed |
| Subject profile no teacher assign | Fixed |
| Student profile no lifecycle CTAs | Fixed |
| Commercial “purchase” labels | Absent — Planned/Available badges only |

---

## Explicitly unavailable (by design)

- Student promotion  
- Child portal auto-provision  
- Live SMS/email dispatch  
- Commercial checkout / free-plan quotas (ED2-06)  
- Full dual-browser realtime soak evidence (residual)
