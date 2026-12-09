# ED2-04F–G — Shared Institutional Records & School Administrator Workspace

**Status:** IMPLEMENTED — stop for consolidated owner review  
**Date:** 2026-12-08  
**Visual baseline:** ED2-04-H1 (owner-accepted Modern Violet authenticated shell)  
**Canonical roadmap mapping:** ED2-04F = people/enrolment · ED2-04G = academic structure + School Administrator ops · delivered as one coordinated checkpoint  
**Out of scope (stopped):** ED2-05+, Timetable/Finance engines, commercial activation, staging provision/deploy, live SMS, commit/push

---

## 1. Visual acceptance (recorded)

Owner reviewed ED2-04-H1 dashboard screenshots, accepted the improved visual direction, and authorized ED2-04F–G. Recorded in `docs/decisions/DECISION_LEDGER.md` and `docs/roadmap/DEVELOPMENT_ROADMAP.md`.

**Pre-flight gates (04A–E / H1):** mandatory functional and security gates passed (suite green aside from Selenium env skips; Brakeman 0; design tokens OK). No blocking defects remained in prior scope before F–G work.

---

## 2. Implemented functionality

### Academic configuration (ED2-04G)
- Academic years (create/edit, date range constraints, draft/active/archived)
- Academic periods within a year (term/semester/custom via country pack suggestions — **not** hardcoded Ghana terms in the universal model)
- Education levels from country packs (GH: Creche→SHS; NG pack supported)
- Classes/sections with campus + academic year + education level + optional capacity + class teacher
- School subject catalogue, offerings, teacher↔class/subject assignments
- Historical years/classes preserved; no automatic promotion/rollover

### People & enrolment (ED2-04F)
- Student directory (search, campus/class/status filters, profiles, edit)
- Guided resumable student registration wizard (personal → placement → guardians → additional → review)
- Transactional, idempotent registration via `StudentRegistrationDraft` + `People::StudentRegistrar`
- Children do **not** require phone/email; no child login accounts created
- Guardian directory/profiles; multi-guardian / multi-child links; reuse existing guardian during registration
- Guardian relationship flags distinguish legal / emergency / financial / portal access (portal defaults false)
- Staff/teacher institutional records independent of membership; invite reuses ED2-03 `Invitations::Issuer` + Team & Permissions
- Enrolment + class placement model with current vs historical placement

### School Administrator / Owner dashboards
- Shared-record stats (students, staff, classes, campuses)
- Current academic year/period
- Incomplete setup checklist + operational quick actions
- Recent audited institutional activity
- Administrator focus eyebrow when membership is school_administrator (without owner roles)
- No fictitious attendance, performance, or revenue

### Navigation
- Adaptive registry groups: **Academic setup** (years, levels, classes, subjects) and **People** (students, guardians, staff, team, invitations)
- Gated by Core permissions (`academics.structure.manage`, `people.*.manage`) — not paid-module unlocks

---

## 3. Shared domain architecture

Separation preserved:

| Concern | Model / service |
|---|---|
| Global identity | `User` + sessions |
| Institutional membership | `Membership` + roles |
| Student record | `Student` |
| Guardian record | `Guardian` + `GuardianRelationship` |
| Staff / teachers | `StaffMember` + `TeachingAssignment` |
| Academic enrolment | `Enrolment` |
| Class placement | `ClassPlacement` (current/historical) |
| Registration lifecycle | `StudentRegistrationDraft` |
| Login invitation | Existing `Invitation` (staff invite only when authorized) |

Organisation → School → Campus boundaries enforced with FKs, school-scoped controllers, and server-side authorization. A person may have an institutional record without an authenticated account.

Architecture note: `docs/architecture/ED2_SHARED_INSTITUTIONAL_RECORDS.md` (updated for F–G delivery).

---

## 4. Database migrations

- `db/migrate/20261208260000_ed2_04fg_shared_institutional_records.rb`
- Tables: `academic_years`, `academic_periods`, `education_levels`, `staff_members`, `class_sections`, `subjects`, `subject_offerings`, `teaching_assignments`, `students`, `guardians`, `guardian_relationships`, `enrolments`, `class_placements`, `student_registration_drafts`
- Check constraints for statuses, date order, capacity; uniqueness on school-scoped names/codes where appropriate

---

## 5. Solution-independent shared-record boundaries

- Shared Core records are available under Core permissions without activating Timetable/Finance/Attendance commercial entitlements
- Navigation does not require unrelated solution subscriptions for minimum shared structure
- Advanced engines (timetable generation, grading, payroll, financial accounts for ED2-08) remain unimplemented and gated

---

## 6. Authorization & privacy

- Every workspace mutation uses `authorize_workspace!` / Gate permissions
- School scoping via `Workspace::SchoolScoped` (no client-only isolation)
- Cross-tenant student access rejected (integration coverage)
- Audited lifecycle actions via `Audit::Recorder`
- Outbox invalidation events: `institution.people.changed`, `institution.academic.structure.changed` (ids/action only — no sensitive PII broadcast)
- Privileged step-up and child identity policies remain unresolved/fail-closed (not weakened)
- Fictional demo data only; no V1 production import

---

## 7. Real-time integration

- Reuses transactional outbox + Action Cable + Solid Queue stack
- Directory/structure mutations publish minimal invalidation payloads scoped to organisation/school
- Clients are expected to re-fetch authorized resources (existing sync contract pattern)

---

## 8. Automated test results

| Check | Result |
|---|---|
| Full Rails suite | **241 runs, 1118 assertions, 0 failures, 0 errors, 2 skips** |
| Focused F–G | `test/integration/workspace_ed2_04fg_test.rb` — **6/6 green** |
| Brakeman | **0 warnings** |
| Design tokens | **OK (no drift)** |
| Asset compilation | Tailwind build + `RAILS_ENV=production assets:precompile` OK |
| bundler-audit | **1 advisory:** ViewComponent 3.27.0 → recommend `>= 4.14.0` (GHSA-8qw7-6phv-7q6p). Not upgraded mid-checkpoint (major bump). Track before production. |

### Outstanding skips (exact reasons)
1. `SelectGeometryBrowserTest#test_standard_select_panel_geometry_matches_trigger_on_design_studio` — `browser driver unavailable: Errno::EPERM ... 8.8.8.8:53` (sandbox/network env; not a product defect)
2. `AuthOnboardingBrowserTest#test_browser_registration_onboarding_and_invitation_acceptance` — same Selenium/env reason

Manual Selenium acceptance for F–G pages was run successfully outside the restricted harness against `http://127.0.0.1:3000`.

---

## 9. Browser verification & screenshots

Artifacts: `docs/acceptance/ED2-04F-G/`

| File | Surface |
|---|---|
| `owner-dashboard-desktop.png` | School Owner home with real shared-record stats |
| `admin-dashboard-desktop.png` / `admin-dashboard-mobile-390.png` | School Administrator home |
| `academic-years-desktop.png` | Academic years |
| `education-levels-desktop.png` | Country-pack levels |
| `classes-desktop.png` / `subjects-desktop.png` | Classes & subjects |
| `students-desktop.png` / `students-*-390.png` | Student directory |
| `student-register-desktop.png` / mobile/tablet | Registration wizard |
| `guardians-desktop.png` / `staff-desktop.png` | Guardian & staff directories |
| `workspace-*-390.png` | Responsive shell |

Verified against populated fictional Sunrise Academy demo persona sessions (`m_school_owner`, `m_school_admin`). Horizon International Academy and Greenfield Academy also received light fictional shared-record seeds without truncating existing data.

---

## 10. Exact local URLs

Base: `http://127.0.0.1:3000` (owner-managed `bin/dev`)

- `/workspace`
- `/workspace/academic_years`
- `/workspace/education_levels`
- `/workspace/class_sections`
- `/workspace/subjects`
- `/workspace/students`
- `/workspace/students/register`
- `/workspace/guardians`
- `/workspace/staff_members`
- Dev Lab personas: `/dev-lab/personas`

---

## 11. HOW TO TEST (concise)

1. Ensure Postgres + owner `bin/dev` on port 3000 with `DEV_LAB_ENABLED=true`.
2. Open `/dev-lab/personas` → **Use session** for Ama School Owner (Sunrise Academy).
3. Create/edit academic year with suggested periods; confirm levels; add class/subject; assign teacher.
4. Register a student through the wizard; on guardians step, reuse an existing guardian for a sibling.
5. Open staff profile → invite (school-scope omit campus; campus-assigned staff invite at campus scope).
6. Switch to Kojo Administrator persona → confirm operations dashboard shows real counts only.
7. Attempt cross-school student URL → redirect/deny.
8. Resize to ~390px and confirm tables/wizard remain usable.

Optional: `bin/rails test test/integration/workspace_ed2_04fg_test.rb`

---

## 12. Remaining blockers / limitations

- ViewComponent security advisory pending major upgrade (tracked; not blocking local F–G review)
- Selenium suite skips inside sandbox remain environment-bound
- Child independent learner identity / privileged step-up still deferred (by design)
- No automatic year rollover/promotion
- No timetable/grading/finance engines
- Staging deployment still deferred
- Commit / push / live SMS / infrastructure provision **not** authorized

---

## 13. GO / NO-GO for ED2-04H

**Recommendation: GO for ED2-04H planning/authorization after owner review of this checkpoint** — functional Core shared records and administrator workspace are in place on the accepted H1 visual baseline.

Do **not** begin ED2-05, ED2-06, Timetable, Finance, or other solution implementation until the owner accepts this consolidated review and explicitly authorizes the next slice.
