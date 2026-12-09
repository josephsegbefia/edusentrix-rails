# ED2-04-H2 — V1 → V2 Workflow Comparison

**Date:** 2026-12-08  
**V1 source:** `/Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-web-nextjs` (read-only)  
**V2 target:** `edusentrix-rails`  
**Rule:** Borrow proven school workflows; do not copy Ghana-hardcoded domain assumptions or V1 tech stack.

---

## 1. Academic years & periods

| | |
|---|---|
| **V1 behaviour** | Periods are first-class admin entities (`admin/periods`). `CreateAcademicPeriodModal` collects year label, term label, start/end (CustomDatePicker), year-end terminal flag; validates end ≥ start and past-date guard (`lib/academic-periods/date-guard.ts`). Launch defaults (`launch-period-defaults.ts`) suggest year labels (`YYYY/YYYY+1` from Aug+), advance prior year, normalize sequential non-overlapping terms (next starts day after previous ends), Ghana-leaning Term 1–3 helpers. Overview modal for lifecycle. |
| **V2 (pre-H2)** | Separate `AcademicYear` + nested `AcademicPeriod`. Single-page create with native date/select + checkbox “seed suggested periods” that auto-creates N equal slices from country pack. No guided preview, overlap/break review, or friendly lifecycle actions. |
| **Missing / inferior** | Guided year+structure wizard; preview of proposed periods/breaks; next-year suggestion from existing year; duplicate-structure-without-enrolments; period timeline UX; CustomDatePicker / design-system selects. |
| **Proposed V2** | 3-step year wizard (details → structure with country-aware suggestions editable → review). Periods managed on year detail via dialogs/drawers + lifecycle actions. Civil dates via `Ui::DatePickerComponent`. No silent auto-current from calendar alone. |
| **Business rules** | Year `ends_on ≥ starts_on`; period dates within year; sequential periods may leave intentional breaks; statuses draft/active/archived (year) and planned/current/completed/archived (period); historical dependents protected. |
| **Auth** | `academics.structure.manage`; school-scoped. |
| **Sources** | V1: `CreateAcademicPeriodModal.tsx`, `AcademicPeriodOverviewModal.tsx`, `lib/academic-periods/*`, `admin/periods/*`. V2: `AcademicYearsController`, models `academic_year` / `academic_period`. |
| **Intentional difference** | V2 keeps year as parent aggregate (clearer history). Country packs suggest period kind/count — not universal 3 Ghana terms. |

---

## 2. Education levels (V1 “grades”)

| | |
|---|---|
| **V1 behaviour** | Grades admin page; seed grades from curriculum; active flags; used as inputs to class bulk create. |
| **V2 (pre-H2)** | Flat list of all pack levels; `seed` action `find_or_create`s **every** pack level as active. Customer-facing keys like `p1`/`kg1` visible. |
| **Missing / inferior** | Stage grouping; select-level / select-stage; preview before activate; custom levels; archive with dependency explanation; hide internal slugs. |
| **Proposed V2** | Template catalogue vs institutional configuration. Staged selection + confirm. Archive safe when dependents exist. Display names primary. |
| **Auth** | `academics.structure.manage`. |
| **Sources** | V1: `admin/grades/page.tsx`, `useSeedGrades`. V2: `EducationLevelsController`, `EducationLevelSeeder`, `Localization::EducationPacks`. |
| **Intentional difference** | V2 country packs (GH/NG); levels are Core shared records, not Academics entitlement. |

---

## 3. Classes / streams (V1 class groups)

| | |
|---|---|
| **V1 behaviour** | `CreateClassGroupsModal` 3-step: Basics (naming letters/numbers/themed/custom, capacity mode) → Grades (per-grade stream counts) → Review (editable names, duplicate awareness, total count). Bulk API (`class-groups/bulk`) school-admin gated, expands strategies to names, skips duplicates, optional subjects/homeroom/capacity. |
| **V2 (pre-H2)** | Single class create form; no bulk; sparse directory. |
| **Missing / inferior** | Bulk wizard; naming conventions; enrolment counts; rich filters; detail tabs (roster/offerings/assignments). |
| **Proposed V2** | Premium directory + individual create with smart name suggestion + **BulkClassCreator** service (transactional, idempotent, preview-only until confirm). Class detail with real roster/assignments only. |
| **Auth** | `academics.structure.manage`; campus/year/level must belong to school. |
| **Sources** | V1: `CreateClassGroupsModal.tsx`, `useBulkCreateClassGroups.ts`, `api/admin/class-groups/bulk/route.ts`. |
| **Intentional difference** | No Leo/AI themed naming in H2 — deterministic conventions only, clearly labelled suggestions. |

---

## 4. Subjects & offerings

| | |
|---|---|
| **V1 behaviour** | `SubjectsSetupModal` loads curriculum templates (or Ghana basic list), multi-select + custom names, explicit create. Assignment modals for grade/class offerings and teacher wizards. |
| **V2 (pre-H2)** | Single subject CRUD; inline “add offering” on show. |
| **Missing / inferior** | Curriculum setup confirm flow; multi-level offerings dialog; copy-from-year; catalogue vs offering clarity. |
| **Proposed V2** | Catalogue + “Set up from curriculum” (templates from country pack, none auto-created). Offerings drawer with multi-level + optional classes, duplicate detection. |
| **Auth** | `academics.structure.manage`. |
| **Sources** | V1: `SubjectsSetupModal.tsx`, assignment modals, `admin/subjects/*`. |
| **Intentional difference** | Templates live in Localization packs, not hardcoded NaCCA-only domain. |

---

## 5. Teacher assignments

| | |
|---|---|
| **V1 behaviour** | `SubjectTeacherAssignmentWizard` + class/subject assignment modals; multi-step choose subjects → teachers/classes → review. |
| **V2 (pre-H2)** | Inline assign on staff show. |
| **Missing / inferior** | Coordinated wizard; bulk; warnings for incompatible refs. |
| **Proposed V2** | Canonical `Academics::TeachingAssigner`; contextual entry from staff/subject/class; no timetable-conflict claims. |
| **Auth** | `people.staff.manage` and/or `academics.structure.manage` as implemented; school scope. |
| **Sources** | V1: `SubjectTeacherAssignmentWizard.tsx`, related assign modals. |

---

## 6. Students

| | |
|---|---|
| **V1 behaviour** | Rich `CreateStudentModal` multi-step (basic info, photo/status, grade/class, subject overrides); admission no / Leo ID patterns; CustomDatePicker; confirmation. Detail with guardian management modal and class assign form. |
| **V2 (pre-H2)** | 5-step Rails registration draft (personal/placement/guardians/additional/review); no photo; basic directory; native inputs. |
| **Missing / inferior** | Premium DataTable; design-system fields; save & exit clarity; institutional ID generation rules; nested guardian link UX; empty illustrated states. |
| **Proposed V2** | Refine existing wizard (do not rebuild); design-system controls; optional photo deferred if storage already exists otherwise skip claim; deterministic ID suggestion from school rules; no child phone/login. |
| **Auth** | `people.students.manage`; child identity gate preserved. |
| **Sources** | V1: `CreateStudentModal.tsx`, `admin/students/*`, `ManageGuardiansModal.tsx`, `AssignStudentClassForm.tsx`. |
| **Intentional difference** | Guardianship ≠ portal access (V2 explicit). No subject-override step until Academics solution. |

---

## 7. Guardians

| | |
|---|---|
| **V1 behaviour** | Manage guardians from student detail; link existing / create new without abandoning flow. |
| **V2 (pre-H2)** | Separate guardian CRUD + registration step with existing guardian select; portal_access defaults false. |
| **Missing / inferior** | In-wizard search/link dialog polish; premium directory/detail. |
| **Proposed V2** | Keep relationship semantics; improve contextual link/create; no auto-merge on contact match. |
| **Sources** | V1: `ManageGuardiansModal.tsx`. |

---

## 8. Teachers / staff

| | |
|---|---|
| **V1 behaviour** | Create/Edit teacher modals; teacher directory and detail with assignments. |
| **V2 (pre-H2)** | StaffMember directory; invite via Issuer; assign teaching. |
| **Missing / inferior** | Guided create; clearer access-status; premium filters/detail composition. |
| **Proposed V2** | Compact guided create; show invitation/membership status without auto-creating identity. |
| **Sources** | V1: `CreateTeacherModal.tsx`, `EditTeacherModal.tsx`, `admin/teachers/*`. |
| **Intentional difference** | Staff record ≠ Workforce/payroll. |

---

## 9. Cross-cutting intentional V2 differences

- Rails + UUID Postgres, Organisation → School → Campus.
- Country packs instead of universal Ghana terms/subjects.
- Core shared records without paid Timetable/Academics/Workforce unlock.
- No fabricated operational seed in owner-managed development DB (H2 policy).
- Outbox/Cable invalidation; minimized PII broadcasts.
- Design system ViewComponents instead of Radix/shadcn V1 stack.
