# ED2-04-H4 — Final closure verification

**Date:** 2026-12-10  
**Scope:** Targeted residual closure (AUD-09 drafts, AUD-14 dual-browser realtime, AUD-10 legacy governance, Active Storage UUID)  
**UI:** Owner premium UI preserved; no redesign; no ED2-05 work.

---

## Executive recommendation

**GO for consolidated owner acceptance of H4.**  
**NO-GO for ED2-04H and ED2-05** until the owner accepts this report.

Full suite: **420 runs, 4332 assertions, 0 failures, 0 errors, 0 skips.**  
Brakeman: **0 warnings.**  
bundler-audit: ViewComponent GHSA-8qw7-6phv-7q6p remains **TRACKED** (hosted release gate).

---

## 1. AUD-09 — Academic / bulk draft security

### Disposition: **Confirmed and corrected**

Session drafts for academic-year create, bulk-class create, and teaching-assign wizards now use `Workspace::BoundSessionDraft`:

- Actor, membership, organisation, school (optional campus) binding  
- 6-hour expiry  
- Revision metadata  
- Cross-context / expired drafts rejected at review/confirm with flash errors  
- Authorization revalidated on confirm steps  

Student registration drafts remain DB-backed (`StudentRegistrationDraft`) with revision + Gate recheck + idempotent `complete!` (unchanged architecture; reconfirmed).

### Source references

- `app/services/workspace/bound_session_draft.rb`  
- `app/controllers/concerns/workspace/bound_session_draft_context.rb`  
- `app/controllers/workspace/academic_years_controller.rb`  
- `app/controllers/workspace/class_sections_controller.rb`  

### Tests (executed)

| Test | Result |
|---|---|
| `test/integration/workspace_bound_session_draft_test.rb` | PASS |
| `test/services/people/student_registrar_h3_test.rb` (incl. idempotent complete) | PASS |

---

## 2. AUD-14 — Dual-browser realtime verification

### Disposition: **Confirmed and corrected** (residual closed)

Executable dual-browser Selenium test with Action Cable `async` adapter in-process, outbox dispatch, and three authenticated sessions:

1. Owner publishes `institution.people.changed` for an east-campus student.  
2. School admin viewer with a dirty form receives a **non-destructive banner** (form value preserved).  
3. After clearing dirty state and refresh, directory shows the new learner.  
4. Campus-scoped admin on main campus does **not** show sibling-campus invalidation banner.  
5. Revoked membership cannot retain workspace / sync shell.  

### Evidence

- Test: `test/integration/workspace_dual_browser_realtime_test.rb` — **PASS** (executed)  
- Screenshots: `docs/acceptance/ED2-04-H4/realtime/`  
  - `viewer-dirty-form-banner.png`  
  - `viewer-directory-after-refresh.png`  
  - `campus-viewer-no-sibling-banner.png`  
  - `revoked-membership-blocked.png`  
  - `evidence.json`  

### Limitations

- Task Centre live job-progress dual-browser soak is covered indirectly via import job path in unit/integration tests; this dual-browser case focused on institution stream invalidation + dashboard/directory reconcile + dirty-form safety + campus filter + revocation.  
- Production uses Solid Cable; test used in-process `async` adapter for real WebSocket delivery to Selenium (same Rails process as Capybara server).

---

## 3. AUD-10 — Legacy governance classification

### Disposition: **Product decision required** (safe current access; no silent remediation)

| Field | Finding |
|---|---|
| Organisation | Oakwood Education Trust (`e93bfba5-…`) |
| Current governance_mode | `independent_school` |
| Schools | Oakwood Preparatory School; Empty Demo School (demo inventory artifact) |
| Memberships | One **school-scoped** `school_administrator` on Oakwood Preparatory only |
| Onboarding provenance | Not an H4 multi-school provisioner path — demo/scenario inventory predating governance_mode enforcement |
| Root cause | Second “empty” demo school attached under an independent_school org without flipping governance_mode or creating organisation_owner |
| Expected modes (options) | (A) Set `educational_organisation` + provision org-owner **only with owner approval**; or (B) relocate/remove Empty Demo School under owner authorization; or (C) leave as-is if Empty Demo School is intentionally non-operational |
| Current access safety | **Safe** — no organisation-scoped elevation; actor limited to one school membership |
| Test School | `independent_school`, 1 school — **correct experience** |
| Sunrise Education Group | `educational_organisation`, 2 schools — **correct** |
| New onboarding | `Onboarding::Provisioner` multi_school → org-scoped `organisation_owner` (tested) |

**Remediation requires explicit owner authorization.** No ownership/membership elevation performed.

Report artifact: `docs/acceptance/ED2-04-H4/governance_misclassification_report.txt`

---

## 4. Active Storage UUID migration verification

### Disposition: **Confirmed and corrected** (verified)

| Check | Result |
|---|---|
| Schema `active_storage_attachments.record_id` | string / varchar (UUID-safe) |
| InstitutionalFile attach + reload | PASS |
| ImportReview `source_file` attach | PASS |
| Authorized download | PASS |
| Anonymous access | unauthorized |
| Cross-organisation token | forbidden |
| Dev DB attachments | **0** attachment rows; **3** blobs (orphans from pre-fix truncations) — **not deleted** without authorization |
| Owner-managed logos | No valid attachments present to migrate; migration deleted only unrecoverable bigint-truncated InstitutionalFile/ImportReview rows |

### Tests (executed)

`test/integration/workspace_attachment_security_test.rb` — **5 runs, PASS**  
`test/controllers/institutional_files_controller_test.rb` — PASS (in full suite)

---

## 5. All 14 findings — final dispositions

| ID | Final disposition | Primary tests (executed in full suite) | Residual |
|---|---|---|---|
| AUD-01 | Confirmed and corrected | `resource_scope_test`, directory isolation paths | None material |
| AUD-02 | Confirmed and corrected | `membership_authorization_test` | None material |
| AUD-03 | Confirmed and corrected | `ed2:h4:integrity_preflight` 0 conflicts | None material |
| AUD-04 | Confirmed and corrected | `h4_b_academic_institutional_test` | None material |
| AUD-05 | Confirmed and corrected | `h4_b_academic_institutional_test`, H3 integrity | None material |
| AUD-06 | Confirmed and corrected | offerings setup / H4-B tests | Inheritance product-open (documented) |
| AUD-07 | Confirmed and corrected | `workspace_ed2_04_h4c_test` | None material |
| AUD-08 | Confirmed and corrected | `student_enrolment_manager_test`, H4C integration | Promotion unavailable (policy) |
| AUD-09 | Confirmed and corrected | `workspace_bound_session_draft_test`, registrar H3 | None material |
| AUD-10 | **Product decision required** (new path corrected; legacy Oakwood flagged) | `provisioner_test` | Legacy org — owner decision |
| AUD-11 | Confirmed and corrected | `dashboard_presenter_test` | None material |
| AUD-12 | Confirmed and corrected | CSV import/export directory tests | None material |
| AUD-13 | Confirmed and corrected | `safe_csv_test`, exporter tests | None material |
| AUD-14 | Confirmed and corrected | `workspace_dual_browser_realtime_test`, channel/broadcaster tests | Solid Cable prod path differs from async test adapter |

Exact source references remain in `ED2-04-H4_FINDINGS_AND_DISPOSITIONS.md` (updated below).

---

## 6. Final quality gate

| Gate | Result |
|---|---|
| Full Rails suite | **420 runs, 4332 assertions, 0 failures, 0 errors, 0 skips** |
| Draft concurrency | PASS (`workspace_bound_session_draft_test`, registrar idempotent complete) |
| Dual-browser realtime | PASS (`workspace_dual_browser_realtime_test`) |
| Attachment security | PASS (`workspace_attachment_security_test`) |
| DB integrity | `ed2:h4:integrity_preflight` → 0 conflicts |
| Brakeman | 0 warnings |
| bundler-audit | VC advisory TRACKED |
| Design tokens / assets | Tailwind build present; no token gate failure in suite |
| Git | Uncommitted H4 work retained locally; **not committed/pushed** |

---

## 7. No-fake-data compliance

Development operational counts unchanged:

- organisations 5, schools 7, campuses 7  
- students/staff/guardians/academic structure **0**  
- memberships 17, invitations 1  

Evidence: `docs/acceptance/ED2-04-H4/baseline_counts_final.txt`

Automated fixtures used **only** in isolated test DB.

---

## 8. Genuine unresolved blockers

1. **ViewComponent** GHSA-8qw7-6phv-7q6p — hosted release gate (no major upgrade in H4).  
2. **Oakwood Education Trust** governance mismatch — product decision; access currently safe.  
3. **Student promotion** — unavailable by policy.  
4. **Commercial pricing / live communications / child identities** — out of scope (unchanged).

---

## 9. Consolidated manual acceptance instructions

1. Sign in on **Test School** — confirm independent-school nav (School Profile, no Organisation governance chrome unless edu-org).  
2. Academic year wizard: start create, open second school context if available — confirm stale draft rejected; complete happy path.  
3. Bulk class wizard: same stale-context check; complete create.  
4. Student registration: complete twice with same idempotency — no duplicate student.  
5. Two browsers, same school admins: create a student in A; with dirty form in B confirm banner only; refresh and see update.  
6. Campus-restricted user: confirm sibling campus events do not drive banners.  
7. Upload school logo (if permitted): replace and retrieve; signed download works; logged-out denied.  
8. Confirm Oakwood “Empty Demo School” decision with owner before any governance remediation.  
9. Do not begin ED2-04H / ED2-05 until this report is accepted.

---

## GO / NO-GO

| Decision | Verdict |
|---|---|
| Consolidated H4 owner acceptance | **GO for review** |
| Begin ED2-04H | **NO-GO** until accepted |
| Begin ED2-05 Communications | **NO-GO** until accepted |
| Commit / push / deploy | **Not performed** |
