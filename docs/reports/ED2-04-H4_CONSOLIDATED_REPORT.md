# ED2-04-H4 — Consolidated report

**Date:** 2026-12-10  
**Authority:** Owner H4 authorization (AUD-01…14)  
**UI:** Owner’s latest premium UI preserved (including uncommitted campus profile work).  
**Stop:** Do **not** begin ED2-04H / ED2-05 until this report is accepted.

---

## 1. Executive assessment

H4 closed the fourteen audit findings as a coordinated corrective checkpoint. Campus isolation and `applicable_scopes` are enforced server-side; academic calendar/assignment/offering paths share canonical services; student lifecycle and guardian async search are operational on profiles; durable CSV import/export safety is in place; dashboard tiles authorize before render; realtime frontend subscription is mounted.

**Full Rails suite (final closure):** `420 runs, 4332 assertions, 0 failures, 0 errors, 0 skips` (2026-12-10).  
**Brakeman:** 0 warnings.  
**bundler-audit:** ViewComponent GHSA-8qw7-6phv-7q6p remains **TRACKED** (no uncontrolled major upgrade).  
**No-fake-data:** development operational people/academic counts remained **0** before and after.  
**Residuals closed:** AUD-09 bound session drafts; AUD-14 dual-browser realtime evidence; Active Storage UUID verified. AUD-10 legacy Oakwood remains owner decision (safe access).

**Recommendation:** **GO for consolidated owner acceptance** / **NO-GO for ED2-04H and ED2-05** until acceptance.  
See also: `ED2-04-H4_FINAL_CLOSURE_VERIFICATION.md`.

---

## 2. Findings dispositions

See [`ED2-04-H4_FINDINGS_AND_DISPOSITIONS.md`](ED2-04-H4_FINDINGS_AND_DISPOSITIONS.md). All AUD-01…14 dispositioned **Confirmed and corrected**, with documented residuals:

- AUD-09: academic-year / bulk-class session drafts still lighter than registration drafts.  
- AUD-14: dual-browser realtime soak not executed.  
- AUD-10: one legacy misclassified org reported read-only (no elevation).

---

## 3–4. Defects reproduced and root causes

Summarized per finding in the dispositions register. Critical reproductions:

- Campus directories without ResourceScope leaked sibling records.  
- Gate ignored `applicable_scopes`.  
- Guardian search endpoint disconnected from Select `async_url`.  
- ActiveStorage `record_id` bigint broke UUID attachments (files + ImportReview).  
- CSV confirm re-uploaded unbound files; class/subject export lacked `exports.run`.

---

## 5. Canonical services consolidated

| Domain | Canonical service |
|---|---|
| Authorization | `Authorization::Gate`, `Authorization::ResourceScope` |
| Academic year lifecycle | `Academics::AcademicYearLifecycle`, `Academics::PeriodPlanner` |
| Teaching assignments | `Academics::TeachingAssigner` |
| Subject offerings | `Academics::SubjectOfferingsSetup` / `SubjectCatalogueSetup` |
| Student registration | `People::StudentRegistrar` |
| Enrolment lifecycle | `People::StudentEnrolmentManager` |
| Guardian relationships | `People::GuardianRelationshipManager` |
| CSV import | `Imports::ReviewCoordinator` + `Tasks::CsvImportJob` |
| CSV export safety | `Exports::SafeCsv` |
| Onboarding | `Onboarding::Provisioner` |
| Dashboard | `Workspace::DashboardPresenter` |
| Capabilities | `Capabilities::Resolver` / `Matrix` |

---

## 6. Authorization changes

- Gate enforces `applicable_scopes` and filters effective permissions.  
- ResourceScope wired to staff/class/campus directories, pickers, assignments/placements.  
- Dashboard tiles omitted without permission; campus counts scoped.  
- Exports require `exports.run`; imports require `imports.run` + durable review.

---

## 7–8. Database constraints and preflight

Migrations:

- `20261210120000_add_revision_to_student_registration_drafts.rb`  
- `20261210130000_ed2_04_h4_academic_teaching_constraints.rb`  
- `20261210140000_create_import_reviews.rb`  
- `20261210150000_fix_active_storage_record_id_for_uuid.rb`  

Preflight evidence: `docs/acceptance/ED2-04-H4/integrity_preflight.txt` — **0 conflicts**.

---

## 9–11. Academic, people, governance corrections

Delivered per AUD-04/05/06/07/08/10. Promotion remains unavailable. Governance misclassification report: `docs/acceptance/ED2-04-H4/governance_misclassification_report.txt`.

---

## 12. Solution-aware architecture

Capability matrix/resolver distinguish implemented / entitled / authorized / prerequisites / operation_available. Commercial solutions remain planned stubs — no prices/quotas (ED2-06).

---

## 13. CSV import/export

Durable ImportReview workflow; all-or-nothing confirm; SafeCsv formula neutralization; honest current-placement columns.

---

## 14. Realtime synchronization evidence

Frontend `institution_sync` Stimulus + Action Cable consumer mounted on workspace layout. Tests: channel, broadcaster, workspace realtime integration. Dual-browser soak: **not executed**.

---

## 15. UI consistency

Owner shell/theme preserved. Student/Guardian profiles gained lifecycle dialogs; subject assign; campus profile owner work retained; phone country alignment CSS retained.

---

## 16. Full test totals

| Suite | Result |
|---|---|
| `bin/rails test` | **407 runs, 4251 assertions, 0 failures, 0 errors, 0 skips** |
| Brakeman | 0 warnings |
| bundler-audit | VC advisory tracked |

---

## 17. Browser evidence

Automated Selenium browser suites for students/staff/campus/academic run as part of the full suite (green). Artifact folders under `tmp/*-review` from prior/local runs. Dedicated H4 multi-viewport capture pack: use those suites + `docs/acceptance/ED2-04-H4/` rake evidence. Dual realtime browser soak: not executed.

---

## 18. Security verification

Fail-closed boundaries retained (child auth, recovery, step-up, ownership transfers, financial authority, live SMS/email). No real providers activated.

---

## 19. No-fake-data evidence

`docs/acceptance/ED2-04-H4/baseline_counts_after.txt` matches pre-H4 operational zeros for people/academic tables.

---

## 20. Remaining genuine blockers

1. ViewComponent major upgrade (GHSA-8qw7-6phv-7q6p) — TRACKED.  
2. Student promotion policy — OPEN.  
3. Dual-browser realtime soak — residual.  
4. Year/bulk session draft parity with registration drafts — residual.  
5. Legacy org misclassification — owner decision (no silent elevation).  
6. Commercial packaging — ED2-06.  
7. Hosted DEP-01B/C — deferred.

---

## 21. Manual owner acceptance instructions

1. Sign in as school owner on Test School; verify dashboard tiles match permissions.  
2. As campus-scoped admin (if available): confirm sibling campus staff/classes hidden; cannot create sibling campuses.  
3. Student registration: search guardians beyond first page; register without placement; enrol/change class/link guardian from profile.  
4. Academic year: add overlapping period → rejected; holiday gap → allowed.  
5. Staff/class/subject: assign class teacher; confirm Class Profile and Staff Profile agree.  
6. CSV: preview mixed file stays non-confirmable; clean file queues import; export students with formula-like names safely.  
7. Open two workspace tabs; mutate directory; observe sync banner/refresh without losing dirty form state.  
8. Confirm no new operational students/staff appeared in owner-managed data unless you created them.

---

## 22. GO / NO-GO

| Gate | Verdict |
|---|---|
| Owner acceptance of H4 | **GO for review** |
| Begin ED2-05 Communications | **NO-GO** until H4 accepted |
| Begin ED2-04H | **NO-GO** until authorized |
| Commit/push/deploy | **Not performed** — requires separate authorization |

---

## Route-to-operation coverage (summary)

Contracts inventory: [`docs/architecture/ED2_CORE_UI_BACKEND_CONTRACTS.md`](../architecture/ED2_CORE_UI_BACKEND_CONTRACTS.md).
