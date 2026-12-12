# ED2-07B+ refinement — Intelligent operating hours

**Date:** 2026-12-11  
**Status:** Implemented for owner review · **STOP** (no ED2-07C/D, no commit/push/deploy)

## 1. Step 2 architecture assessment (before)

- Owner redesign already present: School day window + Arrival/dismissal panels + opening-time assistance.
- Persistence: `opens_at_local` / `closes_at_local` on `school_day_revisions`; guided `arrival_starts_at_local` / `dismissal_ends_at_local` in session answers only.
- Planning engine used premises opens/closes as the lesson placement window.
- No arrival deadline, activities window, live timeline, or multi-arrangement hours advisor.

## 2. Backend / schema

Migration `20261211083000_ed2_07bp_operating_windows` (additive, nullable):

- `arrival_from_local`
- `arrival_deadline_local`
- `activities_start_at_local`
- `activities_end_at_local`
- `dismissal_until_local`
- `operating_window_meta` (jsonb)

**Naming reconciliation**

| Concept | Storage |
|---|---|
| Premises open/close | existing `opens_at_local` / `closes_at_local` |
| Arrival from | `arrival_from_local` (+ guided alias `arrival_starts_at_local`) |
| Arrival deadline | `arrival_deadline_local` (blank = unknown) |
| Activities begin/end | `activities_start_at_local` / `activities_end_at_local` |
| Dismissal until | `dismissal_until_local` (+ guided alias `dismissal_ends_at_local`) |

Null optionals inherit from premises / activities. Approved historical revisions without new columns remain readable.

**Owner DB:** migration applied to local `DATABASE_URL` development DB (additive; existing rows preserved).

## 3. Canonical windows

`SchoolDay::OperatingWindow` resolves premises, arrival, deadline, activities, dismissal with provenance (`explicit` / `inherited` / `suggested` / `unknown` / `derived`), findings, and durations.

## 4. Validation

Nested interval checks (premises order, activities inside premises, arrival ≥ open, deadline rules, dismissal ≤ close). Unusual rolling arrival after activities start is a warning, not a hard error.

## 5. Intelligent recommendations

`SchoolDay::HoursAdvisor` — Core deterministic arrangements (standard / compact / extended buffers). Preserves confirmed opens/closes. Requires explicit “Use this arrangement”. Labels illustrative patterns clearly.

## 6–8. Live timeline, durations, draft persistence

Stimulus `school-day-hours` updates stacked-band timeline + duration metrics. Guided answers persist on Continue / Back / refresh. Hidden advanced fields are disabled so they do not submit accidentally.

## 9–11. Step 3 / planning / snapshot

- Step 3 shows resolved activity boundaries; arrival/dismissal excluded from ordinary lesson placement.
- Planning engine places lessons in the **activities** window.
- Generation contract remains `ed2-07bp.1` with additive optional `operating_windows` on effective structure payloads (no meaning change to existing keys).

## 12. Legacy preservation

Existing opens/closes meaning retained as premises. Missing optionals inherit. Guided sessions with only opens/closes continue.

## 13. Browser verification

URL: http://127.0.0.1:3000/workspace/school_day/guided_sessions/48cdae63-ab48-4a0e-82f8-cadcd8a61c7e  

Verified: Step 2 load, progressive disclosure, suggest arrangements (preserved 07:30–15:00), apply arrangement, Continue → Step 3 with activity window banner.

Evidence: `docs/acceptance/ED2-07B-PLUS/hours/step2-suggestions-ready.png`

## 14. Tests / security (this refinement scope)

- School Day + guided + lifecycle + readiness: **51 runs, 186 assertions, 0 failures/errors/skips**
- Brakeman: **0 warnings**
- bundler-audit: ViewComponent GHSA-8qw7-6phv-7q6p tracked (unchanged release gate)

Full suite not re-run in this pass; prior baseline 527/5176 remains the last full gate unless owner requests a full re-run.

## 15. Migration requirements

Already applied locally. Safe to keep. No data backfill invented arrival deadlines.

## 16. Owner review URL

http://127.0.0.1:3000/workspace/school_day/guided_sessions/new → advance to Step 2 · Operating Hours

## 17. Remaining limitations

- Visual designer capacity summary still primarily activity-based; outer buffer chrome can be polished further.
- Attendance lateness is documented as future — not implemented.
- Full Rails suite / Tailwind rebuild / design-token sweep not re-executed in this checkpoint.
- No commit / push / deploy.
