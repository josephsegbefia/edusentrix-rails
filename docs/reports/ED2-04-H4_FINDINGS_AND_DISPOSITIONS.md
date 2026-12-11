# ED2-04-H4 — Findings and dispositions

**Checkpoint:** Frontend–backend alignment, domain integrity, integrated verification  
**Date:** 2026-12-10  
**Rule:** Do not inherit H3 “Corrected” claims without executable evidence.

Preflight: `bin/rails ed2:h4:integrity_preflight` → **0 conflicts (SAFE)**.  
Baseline counts (dev DB, before/after): organisations 5, schools 7, campuses 7, students/staff/guardians/academic fabric **0**; memberships 17; invitations 1. No operational people/academic records fabricated.

---

## AUD-01 — Complete campus isolation

| Field | Detail |
|---|---|
| **Original defect** | Campus-scoped memberships could reach sibling-campus operational records via staff/class directories, campus CRUD, form pickers, and unscoped mutations. |
| **Source locations** | `Authorization::ResourceScope`, `Workspace::SchoolScoped`, `People::StaffDirectory`, `Academics::ClassDirectory`, `Workspace::{StaffMembers,ClassSections,Campuses,Students}Controller` |
| **Reproduction** | Campus membership + sibling campus staff/class rows listed when directories omitted `relation:`. |
| **Root cause** | ResourceScope existed but was only wired for students; `authorize_scoped_record!` unused; form collections used `current_school.campuses`. |
| **Correction** | Wired `scoped_relation` through staff/class/campus directories and campus pickers; campus filter for TeachingAssignment/ClassPlacement; authorize_scoped_record! on key finds. Shared definitions (years/levels/subjects) remain school-visible by design. |
| **Migrations** | None |
| **Tests** | `test/services/authorization/resource_scope_test.rb` |
| **Disposition** | **Confirmed and corrected** |

### Visibility rule (documented)

- **Shared definitions:** education levels, subject catalogue, academic years/periods — school-visible.  
- **Campus-owned operational records:** students/enrolments/placements, class sections, campus CRUD, campus-bound staff ops, teaching assignments tied to campus classes — ResourceScope restricted when `membership.scope_type == "campus"`.

---

## AUD-02 — Enforce applicable permission scopes

| Field | Detail |
|---|---|
| **Original defect** | `Gate` ignored `Permission#applicable_scopes`; campus `school_administrator` could exercise school-only permissions (`campuses.manage`, `imports.run`, …). |
| **Source locations** | `Authorization::Gate`, `PermissionCatalogue`, `RoleCatalogue` |
| **Correction** | Gate denies when membership scope ∉ applicable_scopes; filters role grants and grant-overrides by scope; `people.guardians.manage` includes `campus`. |
| **Tests** | `test/models/membership_authorization_test.rb` |
| **Disposition** | **Confirmed and corrected** |

---

## AUD-03 — Database relationship invariants

| Field | Detail |
|---|---|
| **Original defect** | Incomplete ancestry/compatibility constraints beyond H3 composite FKs. |
| **Preflight** | H4 extended checks all **0** on owner-managed development DB. |
| **Correction** | Migration `20261210130000_ed2_04_h4_academic_teaching_constraints.rb`: partial unique index one active class_teacher per class; validated composite FK `academic_periods`↔`academic_years` by school. Service-level rules retained where SQL cannot express full business meaning. |
| **Disposition** | **Confirmed and corrected** (additive; no silent data repair) |

---

## AUD-04 — Canonical academic calendar validation

| Field | Detail |
|---|---|
| **Original defect** | Period create/update bypassed `PeriodPlanner` overlap rules; year shrink could orphan periods; concurrent activate risk. |
| **Correction** | Periods validate full year set via PeriodPlanner; lifecycle rejects invalid year date shrink; activate locks school years. Holiday gaps allowed. |
| **Tests** | `test/services/academics/h4_b_academic_institutional_test.rb` |
| **Disposition** | **Confirmed and corrected** |

---

## AUD-05 — Canonical teaching assignment operations

| Field | Detail |
|---|---|
| **Original defect** | Entry points incomplete; weak eligibility; subject profile lacked assign path. |
| **Correction** | `TeachingAssigner` enforces active teacher eligibility, campus compatibility, subject offering presence; SubjectsController `#assign` wired. |
| **Tests** | `h4_b_academic_institutional_test.rb`, `h3_academic_integrity_test.rb` |
| **Disposition** | **Confirmed and corrected** |

---

## AUD-06 — Canonical subject offerings

| Field | Detail |
|---|---|
| **Original defect** | Per-subject offer could link wrong-year/level classes. |
| **Correction** | Catalogue/offer paths filter classes by year + level; ResourceScope on class options; inheritance/override marked product-open. |
| **Disposition** | **Confirmed and corrected** |

---

## AUD-07 — Connect guardian remote search

| Field | Detail |
|---|---|
| **Original defect** | Backend `guardian_search` existed; registration UI loaded first 20 only — no `async_url`. |
| **Correction** | Wired Select `async_url`; draft merges selected guardian; JSON `{ options: [...] }` contract. |
| **Tests** | `test/integration/workspace_ed2_04_h4c_test.rb` (>50 guardians) |
| **Disposition** | **Confirmed and corrected** |

---

## AUD-08 — Complete existing student lifecycle

| Field | Detail |
|---|---|
| **Original defect** | Profile showed history only; no enrol/change class/transfer/withdraw/guardian link ops. |
| **Correction** | `People::StudentEnrolmentManager`, `People::GuardianRelationshipManager`; Student/Guardian profile dialogs; primary_campus edit guarded vs active enrolment. Promotion remains unavailable. |
| **Tests** | `student_enrolment_manager_test.rb`, `workspace_ed2_04_h4c_test.rb` |
| **Disposition** | **Confirmed and corrected** |

---

## AUD-09 — Wizard drafts and concurrency

| Field | Detail |
|---|---|
| **Original defect** | Registration complete lacked Gate recheck/revision; academic/bulk session drafts lacked actor/context binding. |
| **Correction** | Draft `revision` column; increment on `save_step!`; post-lock Gate recheck; ResourceScope placement lookups. Academic/bulk/teaching-assign session drafts now use `Workspace::BoundSessionDraft` (actor/membership/org/school binding, expiry, revision, confirm revalidation). |
| **Migrations** | `20261210120000_add_revision_to_student_registration_drafts.rb` |
| **Tests** | `workspace_bound_session_draft_test.rb`, `student_registrar_h3_test.rb` |
| **Disposition** | **Confirmed and corrected** (final closure verification 2026-12-10) |

---

## AUD-10 — Educational organisation provisioning

| Field | Detail |
|---|---|
| **Original defect** | Multi-school onboarding set edu-org mode but created school-scoped `school_owner` only. |
| **Correction** | Provisioner creates organisation-scoped `organisation_owner` in the same transaction. |
| **Legacy classification** | Oakwood Education Trust: `independent_school` with 2 schools (Empty Demo School demo artifact). Membership remains school-scoped admin on Preparatory only — **access safe**. Remediation requires **owner authorization** (no silent elevation). Test School: independent / 1 school — correct. Sunrise: educational_organisation — correct. |
| **Tests** | `test/services/onboarding/provisioner_test.rb` |
| **Disposition** | **New path: Confirmed and corrected.** **Legacy Oakwood: Product decision required.** |

---

## AUD-11 — Authorized dashboard contributions

| Field | Detail |
|---|---|
| **Original defect** | Counts computed then links nulled — leaked metadata. |
| **Correction** | Authorize before rendering tiles; ResourceScope counts for campus memberships. |
| **Tests** | `test/services/workspace/dashboard_presenter_test.rb` |
| **Disposition** | **Confirmed and corrected** |

---

## AUD-12 — Reviewed and durable CSV imports

| Field | Detail |
|---|---|
| **Original defect** | Re-upload confirm; preview not bound to durable review; partial import by default; unsupported columns silent. |
| **Correction** | `ImportReview` + ActiveStorage + `Imports::ReviewCoordinator` + `Tasks::CsvImportJob`; all-or-nothing; unsupported assignment columns reported; ActiveStorage `record_id` fixed to string for UUID models. |
| **Migrations** | `20261210140000_create_import_reviews.rb`, `20261210150000_fix_active_storage_record_id_for_uuid.rb` |
| **Disposition** | **Confirmed and corrected** |

---

## AUD-13 — Safe and consistent CSV exports

| Field | Detail |
|---|---|
| **Original defect** | Classes/subjects export lacked `exports.run`; formula injection; historical placement fallback. |
| **Correction** | `Exports::SafeCsv`; all exporters gated; current placement blank when none. |
| **Tests** | `test/services/exports/safe_csv_test.rb`, `student_csv_exporter_test.rb`, directory export tests |
| **Disposition** | **Confirmed and corrected** |

---

## AUD-14 — Authorized realtime frontend synchronization

| Field | Detail |
|---|---|
| **Original defect** | Channels/outbox existed; no Action Cable frontend consumer. |
| **Correction** | importmap Action Cable + `institution_sync_controller.js`; workspace layout mount; campus envelope filter; dirty-form banner; reconnect/dedupe. |
| **Tests** | `workspace_dual_browser_realtime_test.rb` (**executed**), `workspace_realtime_sync_test.rb`, channel/broadcaster tests |
| **Browser dual-session soak** | Executed 2026-12-10 — evidence under `docs/acceptance/ED2-04-H4/realtime/` |
| **Disposition** | **Confirmed and corrected** (final closure verification) |

---

## Disposition summary

| ID | Disposition |
|---|---|
| AUD-01 | Confirmed and corrected |
| AUD-02 | Confirmed and corrected |
| AUD-03 | Confirmed and corrected |
| AUD-04 | Confirmed and corrected |
| AUD-05 | Confirmed and corrected |
| AUD-06 | Confirmed and corrected |
| AUD-07 | Confirmed and corrected |
| AUD-08 | Confirmed and corrected |
| AUD-09 | Confirmed and corrected |
| AUD-10 | New path corrected; legacy Oakwood product decision required |
| AUD-11 | Confirmed and corrected |
| AUD-12 | Confirmed and corrected |
| AUD-13 | Confirmed and corrected |
| AUD-14 | Confirmed and corrected |

Final closure verification: `docs/reports/ED2-04-H4_FINAL_CLOSURE_VERIFICATION.md`
