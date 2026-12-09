# ED2-04-H3 — Findings and dispositions

**Working tree baseline:** `master` @ `573bf91` (revamp pages) plus uncommitted log/cache only at audit start.  
**Rule:** Owner UI (directory chrome, wizards, Modern Violet) is preserved. Corrections target domain integrity, authorization, and solution-aware behaviour.

Legend: **Confirmed** = reproduced in current source · **Partial** = mitigated but incomplete · **Not confirmed** = could not reproduce · **Owner-preserved** = already corrected; add regression only.

---

## H3A — Authorization, integrity, drafts

| ID | Finding | Location | Root cause | Severity | Corrective approach | Verification | Disposition |
|---|---|---|---|---|---|---|---|
| H3A-01 | `SchoolScoped#scoped_relation` filters only `organisation_id` + `school_id` | `app/controllers/concerns/workspace/school_scoped.rb` | No campus-scope resource policy; campus membership can receive sibling-campus rows when querying school-wide tables | Critical | Introduce `Authorization::ResourceScope` and route directory/detail/mutation/export scopes through it; campus filter only when `membership.scope_type == "campus"` | `resource_scope_test` | **Corrected** |
| H3A-02 | `current_campus` invents first school campus for school/org memberships | `app/controllers/workspace/base_controller.rb:71` | Convenience default treated as context; unsafe if used as security boundary | High | Keep UI default separate from `membership.campus`; ResourceScope ignores invented campus | `resource_scope_test` school membership case | **Corrected** (UI default retained; not used as security) |
| H3A-03 | Shared academic/people tables lack composite ancestry FKs | `db/schema.rb` (students, enrolments, class_*, subjects, offerings, teaching_assignments, guardians, staff, drafts, years, levels) | Only campuses/memberships/invitations/entitlements have school↔org composite FKs | High | Preflight integrity report + staged unique indexes + composite FKs; gate ambiguous rows | Preflight 0 conflicts; FKs VALIDATED | **Corrected** |
| H3A-04 | Draft lookup by idempotency key ignores actor ownership | `People::StudentRegistrar#find_or_start_draft!`; `StudentsController#register_complete` | Key uniqueness alone; actor stored but not enforced on read | Critical | Bind draft to actor + org + school; reject cross-actor keys; add expiry + completed_steps ledger | `student_registrar_h3_test` | **Corrected** |
| H3A-05 | No step-completion ledger; `current_step` advance treats visit as complete | `StudentsController#register` | Prefill/navigation ≠ completion | Medium | Persist `completed_steps` on save; invalidate dependents on placement change | Registrar unit coverage | **Corrected** |

| H3A-06 | Bulk-class idempotency comments reuse student draft table | `Academics::BulkClassCreator` | Dead unused lookup on student drafts | Low | Remove reuse; rely on duplicate-name skip | Code hygiene | **Corrected** |
| H3A-08 | Teaching-assignment session draft not bound to class section | `ClassSectionsController` assign wizard | Confirm on section B could apply draft from A | Medium | Namespace drafts by section id; reject mismatch on confirm | Controller fix after [H3A audit](0fbab6ec-3e7d-44b4-84dc-e18589116051) | **Corrected** |


## H3B — Academic intelligence

| ID | Finding | Location | Root cause | Severity | Corrective approach | Verification | Disposition |
|---|---|---|---|---|---|---|---|
| H3B-01 | Subject offerings link classes without target year filter | `Academics::SubjectOfferingsSetup` L47–50 | `class_sections.active.where(education_level_id: …)` omits `academic_year_id` | Critical | Scope classes to `year.id` | `h3_academic_integrity_test` | **Corrected** |
| H3B-02 | Class teacher removal leaves active `TeachingAssignment` | `ClassSectionsController#sync_class_teacher_assignment!`; `TeachingAssigner` | Sync only assigns when present; no end/archive previous class_teacher role | High | Canonical `TeachingAssigner.sync_class_teacher!` transactional replace | `h3_academic_integrity_test` | **Corrected** |
| H3B-03 | `SetupProgress` false positives | `Academics::SetupProgress` | Subjects exist ⇒ offerings “done”; any class ⇒ classes done (ignores current year) | High | Year-aware readiness checks; offerings required for subjects step | `h3_academic_integrity_test` | **Corrected** |
| H3B-04 | Activating a year auto-archives other active years via ordinary paths | `YearCreator`, `AcademicYearsController#activate` / update permitting `:status` | Lifecycle mixed into attribute updates; auto-archive on create when `mark_active` | High | Canonical `AcademicYearLifecycle`; block status bypass on ordinary update; document current vs archive policy | Lifecycle unit test | **Corrected** |

| H3B-05 | Country pack ≈ curriculum assumed | `Localization::EducationPacks`, offerings setup copy | Pack keyed by country_code only | Medium | Document curriculum vs country separation; extensible reference model without inventing curricula | Spec + UI copy + `curriculum_note_for` (H3-R) | **Corrected** |
| H3B-06 | Stream naming may use counts | `BulkClassCreator` | Count-based label risk | Medium | Generate from authorized existing labels | Service tests | **Corrected** |
| H3B-11 | Academic year edit UI still exposed status | `academic_years/edit.html.erb`, `_form.html.erb` | UI lag after lifecycle service | High | Read-only lifecycle + Activate guidance; strip `:status` from strong params | [H3B audit](834bd5c8-45d2-43ff-b3a0-9cef973de1ee) follow-up | **Corrected** |
| H3B-12 | Bulk class create did not sync TeachingAssignment for class teacher | `bulk_create` / `BulkClassCreator` | FK set without assignment sync | Medium | Sync after create when teacher present | [H3B audit](834bd5c8-45d2-43ff-b3a0-9cef973de1ee) follow-up | **Corrected** |

## H3C — People / identity

| ID | Finding | Location | Root cause | Severity | Corrective approach | Verification | Disposition |
|---|---|---|---|---|---|---|---|
| H3C-01 | `Student#current_enrolment` falls back to historical | `app/models/student.rb` | Returns `enrolments.max_by` when no active | Critical | Active-only for current; separate historical API | `student_registrar_h3_test` | **Corrected** |
| H3C-02 | `current_class_placement` falls back to any placement | `student.rb` / consumers | Same pattern | Critical | Current-only | Directory + model | **Corrected** |
| H3C-03 | Guardian picker capped at 50 | `StudentsController#load_registration_collections` | Fixed `.limit(50)` | High | Authorized paginated search endpoint + picker | `guardian_search` route | **Corrected** (initial 20 + JSON search) |
| H3C-04 | Invitation accept does not link `StaffMember.user_id` | `Invitations::Acceptor`; staff invite | No `target_staff_member_id` on invitation; acceptor only provisions membership | Critical | Add FK + bind on issue; transactional link on accept; idempotent | `staff_link_acceptor_test` | **Corrected** |
| H3C-05 | Registration always requires campus + academic year | `StudentRegistrar#complete!` | Blocks Finance/Connect-oriented basic student create | High | Allow identity-only complete; placement optional; honest unplaced status | `student_registrar_h3_test` | **Corrected** |


## H3D — Solution-aware capability

| ID | Finding | Location | Root cause | Severity | Corrective approach | Verification | Disposition |
|---|---|---|---|---|---|---|---|
| H3D-01 | Fee Defaulters / Top Performers show value `0` with unavailable flag + tabs | `People::StudentDirectory` | Placeholder zeros and gated tabs still visible | High | Remove operational tabs/metrics until implemented+entitled; empty gate copy only via marketplace | Students directory integration | **Corrected** |
| H3D-02 | No unified capability resolver | Nav/Entitlements/Solutions separate | Missing composable implemented/entitled/permitted/ready API | High | `Capabilities::Resolver` + matrix doc extending existing registries | Code + architecture doc | **Corrected** (foundation) |
| H3D-03 | SetupProgress conflates Core checklist with solution readiness | `SetupProgress`, dashboard | Historical/unrelated existence checks | High | Composable readiness (see H3B-03) | Unit tests | **Corrected** |


## H3E — Import / export

| ID | Finding | Location | Root cause | Severity | Corrective approach | Verification | Disposition |
|---|---|---|---|---|---|---|---|
| H3E-01 | Student/staff CSV import mutates immediately | Controllers + `*CsvImporter` | No preview/confirm workflow | High | Guided preview → confirm; preview non-mutating | Students + staff import integration (H3-R staff preview) | **Corrected** |
| H3E-02 | Import/export authorized via ordinary manage perms | Students/Staff controllers | `imports.run` exists but unused; no export-specific perm | High | Require `imports.run` / `exports.run`; keep manage insufficient | Controllers + role catalogue | **Corrected** |
| H3E-03 | Export uses directory scope (good) but same manage gate | Exporters | Align with ResourceScope + export perm | Medium | Wire ResourceScope + exports.run | Students directory uses scoped relation | **Corrected** |


## Owner-preserved UI

Directory chrome, student/staff/class/subject/team/solutions/tasks/org/schools/campuses premium pages, modal wizards, application illustrations — **do not revert**.

## No-fake-data

Audit used isolated test DB fixtures only. No `demo:seed` / development truncation. Owner-managed development records preserved.
