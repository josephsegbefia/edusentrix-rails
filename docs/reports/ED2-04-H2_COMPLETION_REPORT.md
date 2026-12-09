# ED2-04-H2 — V1-Informed Premium Academic Setup and People Management

**Date:** 2026-12-08  
**Scope:** Corrective checkpoint after owner rejection of ED2-04F–G visual/interaction quality  
**Baseline preserved:** ED2-04-H1 application shell and School Owner dashboard  
**Status:** **IMPLEMENTED — stop for consolidated owner review**  
**Do not begin:** ED2-04H or later phases until this checkpoint is accepted  

Companion: `docs/reports/ED2-04-H2_V1_WORKFLOW_COMPARISON.md`

---

## 1. Owner feedback and disposition

| Feedback | Disposition |
|---|---|
| F–G academic/people pages feel like basic CRUD | Guided wizards, setup rail, premium directories/detail patterns, design-system controls |
| Need intelligent workflows and useful defaults | Deterministic suggestions (next year, period structure, class naming, curriculum templates) clearly labelled; never silent create |
| Guided creation + bulk where appropriate | Academic-year 3-step wizard; bulk class create; curriculum subject setup; multi-level offerings |
| Fresh application-exclusive illustrations | New originals under `app/assets/images/application/illustrations/`; marketing assets untouched |
| Reuse proven V1 business flows | V1 inspected end-to-end; adapted into Rails services — see workflow comparison |
| Absolutely no fabricated institutional data | `Demo::Seeder` no longer calls `SharedRecordsSeeder`; no new ops records injected during H2; prior seed inventoried only |

---

## 2. V1 source inspection

V1 reference: `/Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-web-nextjs` (read-only).

Inspected periods, grades, class bulk create, subjects/curriculum/assignment wizards, students/guardians/teachers, and related hooks/APIs. Findings and V1→V2 mapping are in `ED2-04-H2_V1_WORKFLOW_COMPARISON.md`.

Intentional V2 differences retained: year/period aggregate model, country packs (not Ghana-hardcoded), Core shared records vs commercial solutions, child identity gate, staff ≠ Workforce.

---

## 3. Improved academic setup

| Area | Delivered |
|---|---|
| Setup progress | `Academics::SetupProgress` rail on academic pages; completion from **persisted** records only |
| Academic years | Premium directory + 3-step create (details → structure → review) via `PeriodPlanner` / `YearCreator`; design-system `DatePicker` / `Select` |
| Periods | Managed on year detail with lifecycle-friendly actions; overlap/break preview in review |
| Education levels | Stage-grouped templates; select level / entire stage; confirm activate; custom levels; safe archive; slugs not primary UI |
| Classes | Directory filters; individual create with name suggestion; **bulk** 3-step wizard (`BulkClassCreator`, transactional, preview non-persistent) |
| Subjects | Catalogue vs offerings; curriculum setup with explicit confirm; offerings dialog/drawer pattern |
| Teacher assignment | Canonical `Academics::TeachingAssigner`; contextual from staff/subject/class; no timetable-conflict claims |

---

## 4. People management

| Area | Delivered |
|---|---|
| Students | Premium filters (`SearchField` / `Select`); illustrated empty + empty-search; refined registration wizard (draft resume, guardians, no child phone/login requirement) |
| Guardians | Premium directory empty states; search; link/create within student registration without abandoning draft |
| Staff | Category filters via design-system Select; illustrated empty; invite remains separate from record create; no auto identity/permissions |

---

## 5. Shared components

- Native date/select usages on academic/people forms replaced with `Ui::DatePickerComponent`, `Ui::SelectComponent`, `Ui::SearchFieldComponent`, `Ui::TextFieldComponent`, `Ui::AvatarComponent` where applicable.
- Shared empty partial `workspace/shared/_premium_empty`.
- Defects fixed at component/source usage rather than page-local CSS hacks.

---

## 6. Illustrations

**Manifest:** `app/assets/images/application/illustrations/MANIFEST.md` + `ApplicationIllustrations`

| Key | Origin |
|---|---|
| `empty-academic-years`, `empty-education-levels`, `empty-classes`, `empty-subjects`, `empty-students` | H2 originals |
| `empty-guardians`, `empty-staff`, `empty-search` | H2 originals (added at completion) |
| H1 catalogue retained | Welcome, institutional, invitations, notifications, tasks, empty-records, setup-completion |

Marketing illustrations were not reused in authenticated empty states.

---

## 7. Authorization and entitlements

- Mutations continue to require authenticated identity, active membership, school scope, permissions (`academics.structure.manage`, `people.*`), and entitlement boundaries.
- Core people/structure remain usable without Workforce/Academics commercial unlock for minimum shared records.
- Privileged step-up and invitation semantics unchanged.
- Financial accounts (ED2-08) not implemented here.

---

## 8. No-fake-data compliance evidence

### Controls

- `Demo::Seeder` seeds identity/institutions/entitlements only; **does not** call `SharedRecordsSeeder.seed!`.
- `Demo::SharedRecordsSeeder` marked deprecated for owner-managed DBs; retained for explicit isolated/test use only.
- H2 browser screenshots used Dev Lab persona session only; no new academic/people fabrications created for impressiveness.
- Automated tests use isolated `edusentrix_rails_test` DB + factories/fixtures.

### Owner-managed development DB inventory (pre-existing; **not deleted**)

Operational counts observed at H2 completion (aggregate):

| Metric | Count |
|---|---:|
| Academic years | 5 |
| Academic periods | 15 |
| Education levels | 90 |
| Class sections | 5 |
| Subjects | 5 |
| Students | 10 |
| Guardians | 5 |
| Staff | 5 |
| Enrolments | 10 |
| Teaching assignments | 5 |

Per-school provenance (prior `SharedRecordsSeeder` / F–G demo restore era — **inventory only**):

| School | demo_key | Years | Levels | Classes | Subjects | Students | Staff |
|---|---|---:|---:|---:|---:|---:|---:|
| Sunrise Academy | `sunrise_academy` | 1 | 16 | 1 | 1 | 2 | 1 |
| Sunrise International School | `sunrise_international` | 1 | 16 | 1 | 1 | 2 | 1 |
| Oakwood Preparatory School | `oakwood_prep` | 1 | 13 | 1 | 1 | 2 | 1 |
| Empty Demo School | `empty_school` | 0 | 13 | 0 | 0 | 0 | 0 |
| Horizon International Academy | — | 1 | 16 | 1 | 1 | 2 | 1 |
| Greenfield Academy | — | 1 | 16 | 1 | 1 | 2 | 1 |

**Empty Demo School** has country-pack education levels from earlier seeding but no years/classes/people.  
**Horizon / Greenfield** received light fictional samples when empty under the old seeder path that also targeted `demo_key: nil` schools.

No cleanup performed. Removal requires explicit owner approval.

H2 screenshot/persona activity did not increase fabricated operational catalogues beyond this baseline.

---

## 9. Verification

| Check | Result |
|---|---|
| Full Rails suite | **245 runs, 1176 assertions, 0 failures, 0 errors, 0 skips** |
| `workspace_ed2_04h2_test.rb` | **4 runs, 31 assertions, 0 failures** |
| Brakeman | **0 warnings** |
| `design_tokens:check` | OK |
| Asset illustrations present | Verified under `app/assets/images/application/illustrations/` |
| bundler-audit | **ViewComponent 3.27.0 GHSA-8qw7** — disposition unchanged (upgrade `>= 4.14.0` deferred; hosted release gate) |

### Selenium environment skips (historical / conditional)

`AuthOnboardingBrowserTest` and `SelectGeometryBrowserTest` only skip when:

1. `selenium-webdriver` / Capybara server dependencies raise `LoadError`, or  
2. Chrome WebDriver cannot be instantiated (`browser driver unavailable: …`).

On this completion pass the full suite reported **0 skips** (Chrome available). Skips remain environment-conditional, not product defects.

---

## 10. Screenshots

Stored under `docs/reports/screenshots/ed2-04-h2/` (Sunrise Academy · Ama School Owner persona — existing demo school; not Greenfield impressiveness staging):

| File | Notes |
|---|---|
| `academic_years_1440.png` / `_1920` / `_1024` / `_390` | Directory responsive set |
| `academic_year_new_1440.png` | Guided year create step 1 + suggestion + DatePickers |
| `education_levels_1440.png` | Setup rail + staged configuration |
| `classes_1440.png` / `classes_bulk_1440.png` | Directory + bulk wizard |
| `subjects_1440.png` / `subjects_curriculum_1440.png` | Catalogue + curriculum setup |
| `students_1440.png` / `student_register_1440.png` / `students_empty_search_1440.png` | Directory, wizard, empty-search art |
| `guardians_1440.png` / `staff_1440.png` | People directories |

---

## 11. Exact local review URLs

Owner server: `http://127.0.0.1:3000` (do not kill). Dev Lab personas: `http://127.0.0.1:3000/dev-lab/personas` → **Ama School Owner / Sunrise Academy**.

| Page | URL |
|---|---|
| Academic years | `/workspace/academic_years` |
| Create academic year | `/workspace/academic_years/new` |
| Education levels | `/workspace/education_levels` |
| Classes | `/workspace/class_sections` |
| Bulk classes | `/workspace/class_sections/bulk` |
| Subjects | `/workspace/subjects` |
| Curriculum setup | `/workspace/subjects/curriculum` |
| Students | `/workspace/students` |
| Register student | `/workspace/students/register` |
| Guardians | `/workspace/guardians` |
| Staff | `/workspace/staff_members` |

Greenfield / Horizon remain for owner acceptance schools; H2 did not inject additional demo ops into them.

---

## 12. Owner acceptance instructions

1. Sign in as School Owner (Dev Lab persona **Ama School Owner** or your Greenfield owner account).
2. Walk academic setup rail: year wizard → levels confirm → class bulk preview (cancel without confirming if you do not want records) → curriculum setup preview.
3. Confirm design-system DatePicker/Select (not native browser controls) on year create and bulk class basics.
4. Confirm empty-search illustration on Students with a nonsense query.
5. Confirm guardians/staff empty-state art on a school without those records (or accept illustrated directories on Sunrise with existing prior seed).
6. Confirm no new fabricated records appeared that you did not create.
7. Accept or reject H2 before authorizing ED2-04H.

---

## 13. Remaining blockers / limitations

- Prior F–G / SharedRecordsSeeder operational samples remain in development DB pending owner cleanup approval.
- Empty Demo School still has 13 education levels from earlier pack seed.
- ViewComponent advisory deferred to hosted release gate.
- Optional distinct “academic setup complete” illustration beyond `setup-completion` not required for GO.
- Advanced Workforce/payroll, attendance/performance dashboards, AI Leo providers, and timetable conflict engines remain out of scope.
- Some people detail pages still densify further in ED2-04H if authorized.

---

## 14. GO / NO-GO for ED2-04H

**Recommendation: CONDITIONAL GO for ED2-04H planning only after owner visual/UX acceptance of this H2 checkpoint.**

Functional and security verification for H2 is green. Do **not** begin ED2-04H implementation until the owner accepts the premium academic/people experience and no-fake-data posture.

Do not commit, push, deploy, or activate live SMS/email/payments without separate authorization.
