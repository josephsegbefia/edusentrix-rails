# ED2-04-H3 — Consolidated completion report

**Date:** 2026-12-09  
**Working tree baseline:** `master` @ `573bf91` (owner UI revamps preserved)  
**Recommendation:** **GO for owner review** · **NO-GO for ED2-04H** until H3 accepted

## 1. Objective

Bring shared domain architecture, authorization, integrity, lifecycle, and solution-aware presentation up to the quality of the owner’s improved UI — without a ground-up redesign and without commercial solution builds.

## 2. Confirmed findings → corrections

Full register: `docs/reports/ED2-04-H3_FINDINGS_AND_DISPOSITIONS.md`.

| Slice | Key corrections |
|---|---|
| **H3A** | `Authorization::ResourceScope`; campus-only membership filtering; draft actor bind + expiry + completed_steps; composite ancestry FKs validated after clean preflight |
| **H3B** | Offerings year-scoped class linking; `TeachingAssigner.sync_class_teacher!`; `AcademicYearLifecycle`; year-aware `SetupProgress`; stream suggest_name from existing suffixes; bulk create syncs class-teacher assignments |
| **H3C** | Current enrolment/placement no historical fallback; unplaced registration; guardian_search; staff invite → `user_id` link |
| **H3D** | Removed Fee Defaulters / Top Performers placeholders; `Capabilities::Matrix` + `Resolver`; readiness checks |
| **H3E** | `exports.run` permission; student import preview vs confirm; import/export no longer gated by ordinary manage alone |

## 3. Migrations and integrity

- `20261209142000_ed2_04_h3_domain_integrity.rb` — draft ledger columns, `invitations.target_staff_member_id`, unique ancestry indexes, **NOT VALID** then validated composite FKs
- `20261209143000_ed2_04_h3_validate_ancestry_fks.rb` — VALIDATE after preflight `0` conflicts
- Preflight: `bin/rails ed2:h3:integrity_preflight` → **SAFE** on development + test

No institutional records deleted, merged, or silently rewritten.

## 4. UI / backend alignment

Owner directory chrome, wizards, Modern Violet, and app illustrations preserved. Functional UI adjustments only:

- Student import confirm checkbox + gated import/export buttons
- Unplaced tab / stats replace Finance/Academics placeholder tabs
- Academic year edit/form: lifecycle read-only (no status select); strong params omit `:status`
- Teaching-assign wizard drafts namespaced by class section; confirm rejects cross-section draft
- Bulk class create syncs `TeachingAssignment` when a class teacher is set

### Post-audit residual closures

Follow-up from [H3A](0fbab6ec-3e7d-44b4-84dc-e18589116051), [H3B](834bd5c8-45d2-43ff-b3a0-9cef973de1ee), [H3C–E](be92e0b8-19d6-4ee6-ba2a-8739eb00b514) audits: H3A-06 / H3A-08 / H3B-11 / H3B-12 marked **Corrected**. Still open (docs/policy, non-blocking): H3B-05 curriculum-vs-country; optional nav `solution_key` wiring and staff CSV field-map polish.

## 5. Canonical docs delivered

- `docs/reports/ED2-04-H3_FINDINGS_AND_DISPOSITIONS.md`
- `docs/architecture/ED2_SHARED_CAPABILITY_MATRIX.md`
- `docs/architecture/ED2_SHARED_DOMAIN_INVARIANTS.md`
- `docs/specs/ED2_ACADEMIC_AND_PEOPLE_LIFECYCLE_SPEC.md`
- Updated roadmap, decision ledger, risk register

## 6. Remaining owner decisions (safe behaviour retained)

| Topic | Disposition |
|---|---|
| Student promotion policy | Unavailable / documented boundary |
| Separate “current” year flag vs `active` status | Retained `active` |
| International curriculum packs | Not claimed |
| Full async import Task Centre UX | Preview/confirm delivered; deeper Task Centre polish optional |
| ViewComponent advisory GHSA-8qw7-6phv-7q6p | Tracked; no major upgrade in H3 |

## 7. No-fake-data compliance

- No `demo:seed` / truncate against owner-managed development DB
- Tests used isolated fixtures only
- Removed fabricated zero Fee Defaulter / Top Performer metrics
- Development records preserved; integrity preflight was read-only

## 8. Automated verification

**H3-focused:** 20 runs, 118 assertions, 0 failures.

**Full suite:** 313 runs, 1571 assertions, **0 failures**, 0 errors, **2 skips**.

| Residual | Disposition |
|---|---|
| 2 Selenium environment skips | Unresolved (chromedriver/cache/network restrictions in agent environment). Not claimed passed. |
| Institutional files attach | Intermittently flaky under transactional tests earlier in the gate; final suite green. Continue watching. |

Integrity preflight: **0 conflicting rows** · constraints **VALIDATED**

**Brakeman:** 0 warnings  
**bundler-audit:** ViewComponent 3.27.0 GHSA-8qw7-6phv-7q6p advisory retained (upgrade `>= 4.14.0` deferred — major)

## 9. Local review URLs

Assuming the owner-managed server on port 3000:

- http://localhost:3000/workspace
- http://localhost:3000/workspace/students
- http://localhost:3000/workspace/students/register
- http://localhost:3000/workspace/staff_members
- http://localhost:3000/workspace/academic_years
- http://localhost:3000/workspace/class_sections
- http://localhost:3000/workspace/subjects
- http://localhost:3000/workspace/organisation
- http://localhost:3000/workspace/schools
- http://localhost:3000/workspace/campuses

## 10. Owner acceptance instructions

1. Sign in with an existing school-owner membership (do not seed demo data).
2. Confirm student directory no longer shows Fee Defaulters / Top Performers zeros.
3. Register a student **without** placement; confirm profile shows not enrolled.
4. From a staff profile, invite by SMS (sandbox); after accept in test, confirm staff account link behaviour in tests/evidence.
5. Edit academic year attributes; confirm status cannot be changed except via Activate.
6. Confirm import requires explicit confirmation and export requires export permission.
7. Spot-check that owner premium UI chrome is intact.

## 11. GO / NO-GO

| Gate | Result |
|---|---|
| Owner review of H3 | **Pending** |
| Begin ED2-04H | **NO-GO** until H3 accepted |
| Begin ED2-05 / ED2-06 / commercial solutions | **NO-GO** |
| Commit / push / deploy | **Not performed** (requires authorization) |
