# ED2-07S-03 — Intelligent School Week Designer Report

**Date:** 2026-12-11  
**Status:** Implemented — stop for owner acceptance  
**Evidence:** `docs/acceptance/ED2-07S-03/`  
**Foundation:** ED2-07S-02 (migration `20261211180000` **up** on owner `:55432`)

## Verdict

School week is a usable Core product surface: overview, adaptive one-question setup, live day preview, weekday progression, confirmation into operational routines, routine management, and Timetable readiness linkage — without restoring School Day or implementing Timetable generation/editor.

---

## 1. Implemented user journeys

| Journey | Path |
|---|---|
| Overview (empty / configured) | `/workspace/school_week` |
| Start / resume setup | `POST/GET /workspace/school_week/setup` |
| Answer + live preview | `PATCH` setup + `POST` preview |
| Confirm group → remaining days | AdaptiveFlow `#confirm_current_group!` |
| View / copy / archive / delete routine | `/workspace/school_week/routines/:id` |
| Timetable → School week | Timetable overview note + link |

## 2–4. Structured / flexible / mixed

- Approach question guides flow (`structured` / `flexible` / `mixed` / `unsure`).
- Structured: periods, transitions, breaks/meals, doubles, free-time guidance.
- Flexible: teaching windows without fabricated ordinary periods.
- Mixed: same services; scope + approach selection allow different groups.

Automated evidence: `test/services/scheduling/adaptive_flow_test.rb`.

## 5. Adaptive question behaviour

`Scheduling::QuestionCatalogue` + `Scheduling::AdaptiveFlow`:

- Skips irrelevant questions (flexible skips period length; single day skips grouping; etc.).
- Suggested routine names; reuse path for remaining days.
- Edit previous answers via `edit_answer`.

## 6. Live guidance and validation

- Stimulus `school-week-setup` debounced preview (sequence-protected).
- Server preview uses DayComposer findings; overlap callout for conflicts.
- Preview does not mutate confirmed routines.

## 7–10. Calculations, activities, doubles, free time

Authoritative S-02 services only (DayComposer, DoublePeriodService, FreeTimeAdvisor, TimeAllocationComponent).

## 11–12. Remaining-day progression and reuse

After Mon–Thu confirm, outstanding Friday is set automatically; reuse question offered when a prior routine exists. Original routine unchanged.

## 13–16. Draft recovery, review, confirmation, management

- Setup sessions persist answers + metadata.
- Review lists editable sections.
- Confirmation materializes intervals/assignments and calls `RoutineLifecycle#confirm!`.
- Overview actions: view, copy, archive, delete (safe).

## 17. Timetable readiness integration

- Obsolete “School day removed” copy replaced with School week guidance.
- Continues to consume ED2-07S-02 readiness / `ed2-07s.1` (generation remains false).

## 18. Foundation integrity verification

Retained S-02 tests + new adaptive/integration coverage. No competing scheduling domain introduced.

## 19–20. UI reuse and new components

**Reused:** HeroCard, Card, SelectionCard, TextField, Select, TimePicker, Alert, Button, ActionMenu, EmptyState, PageHeader, SectionHeader, DetailsCard, TimeAllocation, StatCard patterns.

**New (token-aligned, Design Studio documented):**

| Component | Justification |
|---|---|
| `Ui::ScheduleTimelineComponent` | Chronological day view |
| `Ui::WeekProgressComponent` | Adaptive weekday status |
| `Ui::WeekScheduleComponent` | Weekly overview |
| `Ui::OverlapCalloutComponent` | Visual overlap explanation |

Design Studio: `/design-studio/compositions` → “School week schedule visuals”.

## 21–23. Design-system / responsive / a11y

- Modern Violet / Outfit / Source Sans 3 via existing workspace CSS.
- Desktop two-column setup; tablet/mobile stacks with expandable preview.
- Timeline/progress use text labels, not colour alone.
- Browser component evidence: `docs/acceptance/ED2-07S-03/browser/`.
- **Authenticated full setup browser walkthrough:** blocked in agent session by OTP sign-in (owner-managed). Integration tests cover HTTP setup/preview/authz.

## 24–25. Automated and security results

| Gate | Result |
|---|---|
| Full Rails suite | **535 runs, 5221 assertions, 0 failures, 0 errors, 0 skips** |
| Zeitwerk | OK |
| Brakeman | **0 warnings** |
| bundler-audit | ViewComponent advisory **retained** |
| Focused School week | 9 runs / 37 assertions green |

Logs: `docs/acceptance/ED2-07S-03/gates/`.

## 26. Migration preflight

See `docs/acceptance/ED2-07S-03/MIGRATION_PREFLIGHT.md`.  
S-02 migration already applied on owner `:55432`. No new migrations for S-03.

## 27. Owner review URLs

| URL | Purpose |
|---|---|
| http://127.0.0.1:3000/workspace/school_week | Overview |
| http://127.0.0.1:3000/workspace/school_week/setup | Adaptive setup (after Continue / Set up) |
| http://127.0.0.1:3000/workspace/timetable | Readiness link to School week |
| http://127.0.0.1:3000/design-studio/compositions | New visual components |

Requires signed-in school administrator / owner with `scheduling.week.*` (free Core).

## 28. Remaining limitations

| Item | Notes |
|---|---|
| Authenticated browser acceptance of full Scenario A–I in agent session | OTP gate — owner should walk through |
| Individual period drag-edit UX | Duration/bounds driven; fine-grained per-period editor is light |
| Multi-window flexible editor “add window” | First window emphasized; additional via params |
| Solver / subject timetable | Explicitly out of scope |
| ViewComponent GHSA | Release gate retained |

### Implemented vs tested matrix

| Area | Implemented | Automated | Browser |
|---|---|---|---|
| Overview + nav | Yes | Yes | Partial (redirect to sign-in verified) |
| Adaptive questions | Yes | Yes | Unverified authenticated |
| Live preview Stimulus | Yes | Preview endpoint | Unverified authenticated |
| Confirm + Friday progression | Yes | Yes | Unverified authenticated |
| Routine management | Yes | Authz | Unverified authenticated |
| Design Studio visuals | Yes | — | Yes (1440 evidence) |

---

## Stop condition

ED2-07S-03 delivered for owner acceptance. Do not begin ED2-07C/D, Finance, external AI, live messaging/payments. No commit/push/deploy from this checkpoint.
