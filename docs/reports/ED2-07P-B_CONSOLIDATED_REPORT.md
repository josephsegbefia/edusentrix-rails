# ED2-07P + ED2-07B Consolidated Final Report

**Date:** 2026-12-11  
**Checkpoint:** Persona Workspace Foundation + Timetable Configuration  
**Stop condition:** Owner review before ED2-07C / ED2-07D / ED2-08  
**Commit / push / deploy:** Not performed  
**Owner DB / UI:** Preserved (no seed/truncate; no calendar create submitted)

---

## 1. ED2-06J and ED2-07A closure dispositions

| Prerequisite | Disposition |
|---|---|
| **ED2-06J** commercial integrity | **Closed GO** for local Timetable foundation work. Prices unpublished. Live payments / provider activation remain **NO-GO**. Source: `docs/reports/ED2-06J_FORMAL_COMMERCIAL_CLOSURE_REPORT.md`. |
| **ED2-07A** Timetable foundation | **Closed GO** — models, constraints registry, conflict/publish foundations reused by ED2-07B. Generation engine not started. Source: `docs/reports/ED2-07A_TIMETABLE_FOUNDATION_REPORT.md`. |

This checkpoint does **not** reopen 06J/07A scope except where defects were found during final verification (listed below).

---

## 2. Capabilities::Matrix consistency correction

`Capabilities::Matrix` was synchronized with ED2-07P/B permissions so the documented catalogue matches Gate authority:

| Capability key | Permission | Notes |
|---|---|---|
| `core.teaching.assignments` | `teaching.assignments.read` | Own linked staff assignments |
| `core.teaching.roster` | `teaching.roster.read` | Assigned class rosters only |
| `core.family.children` | `family.children.read` | Verified `portal_access_authorized` only; product onboarding blocked |
| `timetable.configure` | `timetable.configure` | Config workspace; students not required |
| `timetable.generate` | `timetable.generate` | ED2-07C placeholder — not operational; snapshot inputs only |

Prior entries (`timetable.operate`, other solution operate rows) retained. Matrix remains documentation/readiness — it does not invent commercial quotas.

---

## 3. Implemented persona workspaces and review URLs

| Persona | Workspace behaviour | Exact review URL(s) |
|---|---|---|
| School Owner | Premium ownership home (School overview), commercial discovery retained | `http://127.0.0.1:3000/workspace` |
| School Administrator | Operations overview; no purchase / `people.roles.assign` | `http://127.0.0.1:3000/workspace` |
| Teacher | Teaching overview + Core teaching nav | `http://127.0.0.1:3000/workspace` · `/workspace/teaching/classes` · `/subjects` · `/students` · `/profile` |
| Parent / Guardian | Family shell; fail-closed activation | `http://127.0.0.1:3000/family` · `/family/children` |
| Multi-membership | Authorized school picker | `http://127.0.0.1:3000/institutional_context` |
| Staff invite / link | Staff directory + profile invite states | `http://127.0.0.1:3000/workspace/staff_members` · `/workspace/staff_members/:id` |
| Timetable config | Overview, calendars, rooms, nested config | `http://127.0.0.1:3000/workspace/timetable` · `/workspace/timetable/calendars` · `/calendars/new` · `/rooms` |

Dev Lab persona sessions (local only): `http://127.0.0.1:3000/dev-lab/personas`

---

## 4. Staff invitation and account-linking verification

- Existing invitation + acceptor architecture retained (staff record ≠ login).
- Staff UI copy states contact details do not grant access; invitations managed from staff profile.
- Owner-browser state: **Teachers & staff = 0** (empty directory; no fabricated staff). Invite UI and empty-state messaging verified; no invitation created (no-fake-data).
- Account-linking path remains the canonical invitation acceptor — not reopened beyond persona account-state presentation on staff show.

---

## 5. Guardian portal restrictions

- Family portal at `/family` is **security-blocked** for product-wide onboarding.
- Access policy: fail-closed; educational data only via verified `portal_access_authorized` relationships.
- Browser evidence: restricted banner + “Disposition: Security blocked.”
- Product policy for guardian invitation / portal activation remains an outstanding owner decision.

---

## 6. Context-switching verification

- Switch is server-authorized via `Auth::SessionManager.switch_membership!`.
- On success: institutional `Current` cleared, flash cleared, Gate/nav recalculated on next request.
- Multi-membership picker lists only operable memberships (Mensah: Teacher @ Sunrise Academy + Parent/Guardian @ Sunrise International).
- **Defect found & fixed during final verification:**
  1. `/institutional_context` used workspace layout without helpers → `NameError` on `current_school` for multi-membership show. Soft chrome + nil-safe sidebar + layout fallback fixed.
  2. Guardian-primary switch redirected to school workspace instead of family. Now routes to `family_root_path` when `Workspace::Persona#presentation == :guardian` (also applied to post-auth destination).
- Regression: guardian switch integration test added; suite green.

---

## 7. Completed Timetable configuration capabilities

Implemented against ED2-07A foundations:

1. Timetable overview (commercial planned banner; no false Generate CTA)
2. Scheduling calendars CRUD (teaching days, campus/school scope, academic year)
3. Teaching periods / breaks with overlap/duration validation
4. Lesson requirements + bulk preview/confirm (effective offerings)
5. Administrator-managed teacher availability (default unconstrained until configured)
6. Rooms / facilities optional catalogue
7. Constraint UI (hard always on; soft enable/weight)
8. `ConfigurationValidator`, `ConfigurationReadiness`, immutable snapshot via `GenerationInputBuilder`
9. Access via entitlement **or** test-only bypass (`EDUSENTRIX_TIMETABLE_CONFIG_TEST_BYPASS=1`) — does not publish commercial availability

**Browser defect fixed:** campus select used `order(:name)` → `StatementInvalid`; corrected to `display_name` on calendars/rooms controllers. `/workspace/timetable/calendars/new` loads with East/Main campus options.

---

## 8. Scheduling readiness and immutable generation-input contract

- Readiness surfaces blockers/warnings; `ready_for_generation_request?` remains false until ED2-07C.
- Immutable validated snapshots: `Timetable::Version` status `validated`, source `configuration_snapshot`.
- **Schema `ed2-07b.1`** keys: `schema_version`, `correlation_id`, `built_at`, `calendar_id`, `calendar_revision`, `context`, `teaching_days`, `teaching_intervals`, `classes`, `effective_subjects`, `lesson_requirements`, `eligible_teachers`, `teacher_availability`, `facilities`, `fixed_allocations`, `hard_constraints`, `soft_constraints`, `constraint_priorities`, `validation`, `readiness`.
- PII minimized (no student names, guardians, finance, credentials).

Owner browser: **0 calendars** — readiness panel not exercised on live empty DB (covered by automated tests). Form path verified without create.

---

## 9. Selected scheduling solver architecture and technical justification

**Status:** Recommendation recorded; **engine not implemented**; owner approval required before ED2-07C.  
Source: `docs/architecture/ED2_TIMETABLE_GENERATION_ENGINE_DECISION.md`.

**Selected architecture — Hybrid:**

1. **In-process Ruby constraint layer** (started in 07A/07B): hard/soft registry, conflict detector, publish gates, immutable input snapshots.
2. **Generation worker** (future, durable jobs + Task Centre):
   - **Phase A:** Ruby constructive heuristic + backtracking for typical school sizes; deterministic seeds; infeasibility reports.
   - **Phase B (optional):** OR-Tools CP-SAT sidecar only if Phase A hits documented scale/quality limits.

**Justification:** V1 had no production auto-solver (manual + overlap validation). Pure Ruby Phase A maximizes Rails fit, explainability, and ops simplicity. CP-SAT remains optional — do **not** install an external solver in this checkpoint.

---

## 10. Outstanding scheduling and product-policy decisions

1. Approve hybrid Phase A (and Phase B criteria) before ED2-07C implementation.
2. Guardian invitation / portal activation policy.
3. Teacher self-service availability approval workflow.
4. Cross-campus generation coordination for shared teachers.
5. Production payment / pricing / provider gates (separate from this checkpoint).
6. ViewComponent GHSA advisory resolution before production release.

---

## 11. Actual browser workflow results

Owner-managed `bin/dev` at `http://127.0.0.1:3000` via Dev Lab persona sessions (canonical session manager; not an auth bypass).

| Flow | Result | Evidence |
|---|---|---|
| Family restricted portal | Pass — security-blocked disposition | `docs/acceptance/ED2-07P/family-restricted.png` |
| Owner home | Pass — School overview, empty people/classes | `docs/acceptance/ED2-07P/owner-dashboard.png` |
| Admin home | Pass — Operations overview | `docs/acceptance/ED2-07P/admin-dashboard.png` |
| Teacher home | Pass — Teaching overview; My classes/subjects/students = 0 | `docs/acceptance/ED2-07P/teacher-dashboard.png` |
| Context switcher | Pass after helper fix — multi-school list | `docs/acceptance/ED2-07P/context-switcher.png` |
| Staff directory | Pass — empty; records ≠ login copy | `docs/acceptance/ED2-07P/staff-directory-empty.png` |
| Timetable overview | Pass — planned banner; 0 calendars/rooms; no Generate claim | `docs/acceptance/ED2-07B/timetable-overview.png` |
| New calendar form | Pass after campus `display_name` fix; year empty (no fabrications) | `docs/acceptance/ED2-07B/calendar-new.png` |
| Calendar create | **Not submitted** (no-fake-data) | — |

---

## 12. Full regression totals

| Gate | Result |
|---|---|
| Full Rails suite (post matrix + verification fixes) | **498 runs, 5062 assertions, 0 failures, 0 errors, 0 skips** |
| Focused institutional / sidebar / onboarding routing | Green |
| Persona / family / teaching / timetable config tests | Green |

---

## 13. Brakeman, dependency audit, design-token, asset compilation

| Gate | Result |
|---|---|
| Brakeman | **0 warnings** (Controllers 67 / Models 68 / Templates 243) |
| `bundler-audit` | **1 retained medium advisory** — `view_component` 3.27.0 / GHSA-8qw7-6phv-7q6p (incomplete fix for slot/`with_content` leak). Solution: `>= 4.14.0`. Tracked production release gate — not upgraded in this checkpoint. |
| Design tokens | **OK (no drift)** via `bin/rails design_tokens:check` |
| Tailwind / assets | **`bin/rails tailwindcss:build` OK** (v4.3.5, Done in 120ms) |

---

## 14. No-fake-data compliance

- Owner development database not seeded/truncated for this checkpoint.
- Demo identity/entitlement fixtures used only through Dev Lab allowlisted personas.
- Browser walks used empty operational state (0 students/staff/classes/calendars).
- No calendar, staff, invitation, or guardian relationship created during verification.
- Timetable commercial availability not published.

---

## 15. Remaining blockers

1. **Owner approval** of generation engine choice before any ED2-07C code.
2. **Guardian portal product policy** (still security-blocked).
3. **Academic fabric** (years/classes/offerings/assignments) required before live readiness can turn green — intentional empty owner DB.
4. **ViewComponent advisory** before production release.
5. **Commercial Timetable / payments / providers** remain out of scope (06J NO-GO items).

Defects discovered in final verification were fixed locally (institutional context chrome; guardian post-switch destination; campus `display_name` ordering). No further open implementation defects identified for this checkpoint.

---

## 16. GO / NO-GO for ED2-07C + ED2-07D

| Decision | Verdict |
|---|---|
| ED2-07C **planning** (after owner review + explicit engine approval) | **CONDITIONAL GO** |
| ED2-07C **implementation** start automatically | **NO-GO** |
| ED2-07D | **NO-GO** (not authorized) |
| ED2-08 Finance | **NO-GO** |
| Commercial Timetable availability / published prices / live providers | **NO-GO** |
| Commit / push / deploy of this checkpoint | **NO-GO** until owner review |

---

## Stop

Stopped for owner review. Generation engine not begun. Owner-managed database and current UI preserved.
