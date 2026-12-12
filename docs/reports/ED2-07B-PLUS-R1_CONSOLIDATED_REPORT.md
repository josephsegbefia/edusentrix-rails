> **SUPERSEDED — ED2-07B+ RESET (2026-12-11)**  
> Owner authorized complete removal of the previous School Day implementation.  
> This document is historical only. It is **not** a requirement for any replacement feature.  
> Replacement School Day work requires a separate owner-approved specification.  
> See `docs/reports/ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`.

# ED2-07B+ R1 — Guided Setup Intelligence, Validation and UX Hardening

**Status:** Implemented for owner acceptance — stop. No commit / push / deploy.  
**Date:** 2026-12-11  
**Owner session preserved:** `718c9214-0886-40ce-998c-7d3530ad061e`

## 1. Actual root causes

| ID | Defect | Root cause |
| --- | --- | --- |
| SDD-001 | Invalid operating hours allowed progression | `GuidedQuestionnaire#advance!` merged answers and advanced with **no** `OperatingWindow` error gate. Preview findings were display-only. |
| SDD-002 | Errors not clearing after correction | Findings were server-rendered once; Stimulus timeline refresh did not recompute validation. |
| SDD-003 | Opaque zero-candidate outcome | Engine returned a generic `no_valid_candidate` insight; no structured capacity breakdown or recovery UI. |
| SDD-004 | No corrective alternatives | Exact preference product only; no bounded repair over period/duration/transition. |
| SDD-005 | Generation dead-end | Candidates step had empty state without Edit / Review / Regenerate; answers remained in DB but were unreachable in UI. |
| SDD-006 | Progress showed Step 1 of 7 | `current_step == "candidates"` is outside wizard `steps`, so `index` was `nil` → `0`. |
| SDD-007 | Green success for zero candidates | `generate` always set `notice: "Generated N validated alternative(s)…"`. |
| SDD-008 | Incomplete review | Review step rendered only a one-line hint. |

### Original zero-candidate cause (session `718c9214-…`)

Verified from persisted answers + engine replay:

- Activity window **07:30–14:30** (420 minutes).
- Fixed assembly **07:45** with **hidden default duration 15→20 minutes** (UI did not expose duration).
- Fixed lunch **12:00** with **hidden default duration 60→40 minutes**.
- Free after fixed: aggregate **345** minutes, longest contiguous **240**.
- Requested **10 × 40** with **5**-minute transitions (and 2×15 breaks now included in planning).
- Placement across fragmented intervals cannot host 10 periods; engine finished in ~8 ms with 0 exact candidates.

Answers were **never deleted**. Status remained `in_progress`, step `candidates`.

## 2. Defect disposition register

| ID | Disposition | Evidence |
| --- | --- | --- |
| SDD-001 | **Fixed** | Server `BlockingValidation` on hours advance; integration test blocks 16:30 dismissal. |
| SDD-002 | **Fixed** | Client `computeFindings` / `renderFindings` on every hours input. |
| SDD-003 | **Fixed** | Structured insights + capacity detail; results page shows diagnostics. |
| SDD-004 | **Fixed** | Bounded repair search; adjusted candidates preserve fixed anchors. |
| SDD-005 | **Fixed** | Edit / Return to review / Regenerate / section edit actions on results. |
| SDD-006 | **Fixed** | Results eyebrow: “Compare arrangements”; not Step 1. |
| SDD-007 | **Fixed** | Success notice only when candidates exist; alert when none. |
| SDD-008 | **Fixed** | Full review summary with per-section Edit. |

## 3. Guided-session recovery

- `edit_step` / `resume` member routes.
- Generation stores `generation_input_revision` fingerprint; answer changes mark `candidates_stale`.
- Stale candidates cannot be selected.
- Select uses transaction + lock; completed session redirects to existing draft.
- Answers never cleared by generate.

## 4. Owner session recovery status

| Field | Value |
| --- | --- |
| ID | `718c9214-0886-40ce-998c-7d3530ad061e` |
| Status | `in_progress` (unchanged; not reset) |
| Step | `candidates` |
| Answers | Intact (name, hours, assembly/lunch starts, 10 periods, breaks, objectives) |
| Durations | Still absent in answers → engine uses **suggested** 20/40 (explicit fields now in UI for future edits) |
| Post-fix replay | **6 adjusted candidates** (e.g. 7×40, 6×40) without moving fixed starts |

**Owner review URL:** `/workspace/school_day/guided_sessions/718c9214-0886-40ce-998c-7d3530ad061e`  
(Must be signed in as the original actor on Test School.)

## 5–11. Feature summary

- **Scope:** “Education levels (planning categories)” + optional institutional levels + campus; clarified non-assignment wording.
- **Operating hours:** Owner two-column UI preserved; live findings; dismissible recommendations; Apply explicit.
- **Activities:** Assembly / lunch / nap durations + placement fields; suggested defaults labeled.
- **Teaching capacity:** Includes compulsory + break minutes; “Remaining time” / “Time shortage”; preliminary-estimate wording.
- **Breaks:** Simple mode preserved; totals still correct; ordinary breaks now fed into planning inputs.
- **Objectives:** Existing three kept; added balance / preserve duration / preserve count / avoid long runs / minimize transitions; balanced weighting documented (not ranked checkboxes).
- **Review:** Full summary + Edit per section.
- **Generation:** Diagnostics + bounded repair + timeline comparison + recovery actions.
- **Navigation:** Shared footer — Back left, Continue/Generate right.

## 12. Zero-candidate reason (established)

Fragmented free intervals after fixed assembly/lunch could not place **10×40** with transitions; compounded by undisclosed default durations and previously ignored break placement. Not a data-loss failure.

## 13–15. Diagnostics / evidence

- Planning engine tests: known feasible **6×40** with assembly 20 + lunch 40 + 2×15 breaks → candidates.
- Challenging **8×40** / owner **10×40** → adjusted alternatives or truthful no-fit insights.
- Integration: invalid hours gate; recovery actions; unauthorized session denied.

## 16. Shared navigation

Wizard footer component pattern: Back (`button_to` own form) + Continue (`form="school-day-guided-form"`) / Generate arrangements.

## 17. Browser workflows

- Automated non-browser suite green (below).
- System/browser Selenium suite: **17 DNS `EPERM` errors in agent sandbox** (environment limitation) — owner should re-run local system tests / manual acceptance from recovered session.
- Cursor browser acceptance folder: `docs/acceptance/ED2-07B-PLUS-R1/` (this report + logs). Full interactive screenshot pass deferred to owner machine with `bin/dev` running.

## 18. Regression / security

| Gate | Result |
| --- | --- |
| Non-browser Rails tests | **543 runs, 2739 assertions, 0 failures, 0 errors, 0 skips** |
| Full suite including browser | 562 runs, 2739 assertions, 0 failures, **17 errors** (Selenium DNS in agent), 2 skips |
| Guided / planning / hours tests | Green |
| Brakeman (Ruby API) | **0 warnings, 0 errors** |
| bundler-audit | ViewComponent advisory **retained** (GHSA-8qw7-6phv-7q6p) — tracked release gate |
| Tailwind build | OK |
| Zeitwerk | OK |
| Migrations | **None required** for R1 |

## 19. Database migrations

None. No owner DB reset. No fabricated operational records. Owner session not mutated by implementation work (read-only inspection / engine replay in process memory).

## 20. No-fake-data compliance

Observed. Synthetic coverage uses isolated test graph only.

## 21. Owner review URLs

1. Recovered session: `/workspace/school_day/guided_sessions/718c9214-0886-40ce-998c-7d3530ad061e`
2. Structures index: `/workspace/school_day/structures`
3. New guided setup: `/workspace/school_day/guided_sessions/new`

## 22. Remaining limitations / deferred

- Full custom activity catalogue UI (registration, worship, clubs, …) — durations for built-ins shipped; richer add/remove catalogue **partially deferred**.
- Per-break advanced editor (individual fixed starts / reorder) — data model permitted via `custom_breaks`; simple mode remains primary UX.
- Flexible activity placement (`recommend` / window) — fields reserved; engine still places fixed anchors first.
- Objective ranking UI (drag order) — balanced weighting only.
- System browser suite in CI agent — DNS restriction; re-verify locally.
- ED2-07C/D not started.

## Implemented vs deferred

| Area | State |
| --- | --- |
| Hours validation + live clear | Implemented / tested |
| Generation recovery UX | Implemented / tested |
| Diagnostics + repair search | Implemented / tested |
| Review + nav + progress/flash | Implemented / tested |
| Activity durations | Implemented / tested |
| Breaks in planning | Implemented / tested |
| Scope wording + institutional levels | Implemented |
| Advanced custom activities catalogue | Deferred (partial) |
| Advanced per-break designer | Deferred (partial) |
| Owner interactive screenshot pack | Unverified in agent (env) — ready for owner |

## Stop condition

ED2-07B+ R1 complete for owner acceptance. Do not start ED2-07C/D. Do not commit/push/deploy.
