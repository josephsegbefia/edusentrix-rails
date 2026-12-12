# ED2-07S-R2-H2 — Daily Schedules Simplification & Timetable Responsibility Separation

**Status:** Ready for owner retesting  
**Date:** 2026-12-12  
**Principle:** Daily Schedules establishes ordinary teaching opportunities and protected activities. Timetable arranges subject lessons — including single, double, triple and extended sessions — without mutating the shared routine.

**Out of scope:** ED2-07C / ED2-07D implementation · Finance · migrations · commit / push / deploy · owner draft mutation

---

## 1. Owner-approved responsibility separation

Creating double, triple or combined teaching periods belongs to **Timetable**, not Core Daily Schedules.

This decision **supersedes** the earlier ED2-07S-R2-H2 period-selection integrity prompt. That investigation report is retained as historical evidence and marked superseded: `ED2-07S-R2-H2_SELECTION_INTEGRITY_REPORT.md`.

Recorded in:

- `docs/decisions/DECISION_LEDGER.md`
- `docs/roadmap/DEVELOPMENT_ROADMAP.md`
- `docs/specs/ED2_TIMETABLE_SPEC.md`
- `docs/architecture/ED2-07S_UNIFIED_SCHEDULING_ARCHITECTURE.md`
- `docs/specs/ED2-07S_UNIFIED_SCHEDULING_SPEC.md` (`q.double_periods` marked superseded)

---

## 2. Removed frontend controls

Removed from the Daily Schedules editor and Design Studio compositions:

- Period-selection checkboxes
- Multi-period selection mode / counters / Clear selection
- **Combine periods** button
- Split combined periods row actions
- Combination-specific hints (“Make a double period…”)
- Help copy instructing administrators to combine periods
- `combined_units_json` hidden field and Stimulus combine/selection targets

Retained editor actions: Add activity, Add break, Lesson times, Undo, Redo, How to use, Save schedule, Make active, weekly exception flow.

---

## 3. Removed or restricted backend operations

| Path | Treatment |
|---|---|
| `POST …/routines/:id/combine` | **Route removed** |
| `POST …/routines/:id/split` | **Route removed** |
| Controller `combine` / `split` actions | **Removed** |
| `params[:combined_units_json]` / `schedule[combined_units]` | **Ignored**; document always stores `combined_units: []` |
| `Scheduling::EditorDocument.from_hash` | Forces `combined_units` empty |
| `Scheduling::EditorPreview` | No longer applies structural combines; emits info finding if stale combined units appear |
| Legacy questionnaire `q.double_periods` combine | No longer materialises merges; info finding deferred to Timetable |

Regression: `test/controllers/workspace/school_week/routines_combination_boundary_test.rb`.

---

## 4. Existing combination-record inspection (owner DB, read-only)

Database: `edusentrix_rails_development` on `127.0.0.1:55432`.

| Check | Result |
|---|---|
| Owner draft `430bfb95-610f-46da-b68b-3671b0de630f` | **Present** — `Primary — Regular school day`, `draft` |
| Baseline fields | 08:10 start, 14:30 end, 40 min lessons, 0 transition, weekdays Mon–Fri, Primary levels retained |
| `editor_document.combined_units` | `[]` |
| Routines with draft combined units | **0** |
| Intervals with `merged_block.combined` | **0** |
| Total routines in DB | 1 draft (owner draft only) |

Log: `docs/acceptance/ED2-07S-R2-H2/gates/owner-draft-inspection.log`

**No owner data conversion required.** No silent split/delete performed.

---

## 5. Reusable scheduling services retained

| Asset | Decision |
|---|---|
| `Scheduling::DoublePeriodService` | **Retained** as Timetable adjacency / barrier math; documented as not a Core write path |
| `DayComposer`, `FreeTimeAdvisor`, `TimeMath`, conflict detection | Unchanged |
| `merged_block` jsonb column | **Retained** for historical compatibility and future Timetable occupancy metadata — **no migration / no drop** |
| `period_overrides` on editor document | **Retained** for legitimate individual period duration variation (no merge UI disguised as doubles) |
| Generation builder `structural_double_periods_payload` | Still reads historical merged intervals; Core no longer creates them |

---

## 6. Historical compatibility

- Confirmed operational intervals with `merged_block` (none present) would remain readable.
- Generation contract `ed2-07s.1` continues to expose ordinary periods, protections, transitions.
- Core no longer requires pre-combined teaching intervals for future Timetable generation.
- Previous selection-integrity evidence preserved under the same acceptance folder.

---

## 7. Schema and migration decisions

**No migration applied.**  
`scheduling_routine_intervals.merged_block` kept. Dropping columns solely because UI was removed is explicitly out of scope.

---

## 8. Individual period adjustments

`period_overrides` remains on `EditorDocument`. Core still supports ordinary lesson duration, transitions, and activities that change subsequent calculations. No alternative “merge periods” control was introduced.

Note: a dedicated per-period duration editor UI was not part of this checkpoint; the data contract is preserved for future Core refinement without recreating Timetable doubles.

---

## 9. Simplified timeline presentation

Rows now show:

`time range | slim category accent + icon | name | duration | quiet ⋯ menu`

- No selection checkboxes
- No purple marker dots under icons
- Compact spacing; duration aligned with actions
- Ghost icon-only ActionMenus
- Lighter treatment for transitions and unallocated rows
- Heading: **N lessons · M blocks**

Premium H1 chrome preserved (sticky Undo/Redo/Save, activity modal, Modern Violet, Outfit / Source Sans 3).

---

## 10. Accurate unallocated-time representation

Acceptance baseline 08:10–14:30 / 40 / 0:

| Metric | Expected | Verified |
|---|---|---|
| Teaching periods | 9 | Yes |
| Teaching minutes | 360 | Yes |
| Transition | 0 | Yes |
| Unallocated | 14:10–14:30 · 20 min | Yes (timeline + summary) |
| Window | 380 minutes | Yes |

Unallocated is not auto-classified as confirmed free time.

---

## 11. Updated Design Studio

`app/views/design_studio/sections/_compositions.html.erb`:

- Removed selectable timeline demo and combine hint
- Shows unallocated row and Timetable-oriented tip copy
- Keeps ordinary periods, transition, break, sticky save demo

---

## 12. Updated ED2-07C requirements

Documented for future generation (not implemented):

- Allocate subjects across consecutive ordinary period units
- Support single / double / triple / extended sessions
- Respect period boundaries, transitions, protected activities
- Prevent teacher / room / class conflicts
- Mandatory vs preferred arrangements; clear infeasibility reporting
- Hybrid Ruby + optional CP-SAT direction unchanged
- Do **not** require Core pre-combined intervals

---

## 13. Updated ED2-07D requirements

Documented for future manual editor (not implemented):

- Create / split / move extended subject lessons per class
- Selecting eligible consecutive periods happens in Timetable
- Must **not** mutate the shared Daily Schedules routine or force the same arrangement on other classes

---

## 14. Generation-contract compatibility

`ed2-07s.1` remains the Core→Timetable contract. Architecture updated so Timetable consumes ordinary periods and protections; structural doubles are Timetable-owned occupancy over those periods. Transition reclaim inside extended lessons is an explicit future owner decision.

---

## 15. Actual browser verification

Isolated browser test: `workspace_school_week_r2_h2_selection_browser_test.rb` (repurposed for separation).

Verified:

1. No combination checkboxes / Combine / Clear selection / double-period hints  
2. Timeline shows 08:10–14:10 teaching + 14:10–14:30 Unallocated  
3. Activity modal Add break still works  
4. Transition change recalculates  
5. Undo/Redo still available  
6. Responsive captures at 1440 / 1280 / 768 / 390  

Paired H1 browser regression also green.

Direct-request verification via integration tests: combine/split routes 404; manipulated `combined_units_json` ignored; preview keeps separate 08:10–08:50 and 08:50–09:30.

---

## 16. Responsive screenshots

| Path | Content |
|---|---|
| `browser/11-editor-no-combine-1440.png` | Editor without combine/selection |
| `browser/12-unallocated-no-checkboxes-1440.png` | Unallocated row visible |
| `after/unallocated-no-combine-1440.png` | After copy |
| `browser/13-activity-modal-1440.png` | Activity modal |
| `browser/14-editor-1280.png` / `768` / `390` | Responsive |
| `before/owner-timeline-finding.png` | Prior owner finding (historical) |

---

## 17. Exact automated regression results

| Gate | Result |
|---|---|
| Focused component + boundary + foundation | **25 runs, 101 assertions, pass** |
| H2 separation + H1 browser | **2 runs, 40 assertions, pass** |
| Full Rails suite | **595 runs, 5576 assertions, 0 failures, 0 errors, 0 skips** |
| Brakeman | **0 warnings** |
| Zeitwerk | **All is good!** |
| Design tokens | **OK (no drift)** |
| Tailwind | **Done** |
| Bundler audit | **Known release-gate advisories retained** (`view_component` GHSA-8qw7; `image_processing` GHSA-jm85 / GHSA-v99p) — not newly introduced |
| Git diff | Captured under `gates/*-separation*` |

---

## 18. Security findings

- Brakeman clean.
- Existing ViewComponent advisory retained as release gate (unchanged disposition).
- `image_processing` advisories present in audit; not resolved in this checkpoint.
- Combine endpoints removed; tenancy/auth on remaining write paths unchanged.

---

## 19. Owner draft preservation

Draft `430bfb95-610f-46da-b68b-3671b0de630f` inspected read-only and left unmodified (same `updated_at` / `lock_version` after work). No confirm, discard, reset, fabricated operational records, or migrations on the owner database.

---

## 20. Remaining limitations and future decisions

1. Dedicated UI for editing individual period durations (`period_overrides`) is not shipped here — contract preserved.
2. Transition reclaim vs retain inside Timetable extended lessons — **future owner decision**.
3. Solver / manual Timetable extended-lesson UX — ED2-07C / ED2-07D only.
4. Historical selection-integrity report supersession is documentary only.
5. Legacy questionnaire recovery still surfaces `q.double_periods` as an informational Timetable hand-off (combine option and unit checkboxes removed; `combine` answers coerced to `later`).

---

## 21. Exact owner retest instructions

On the preserved **Primary — Regular school day** draft:

1. Open School week → open the draft editor.  
2. Confirm there are **no** period checkboxes, **no** Combine / Clear selection, **no** “Make a double period” hint.  
3. Confirm timeline: Periods 1–9 (08:10–14:10) plus **14:10–14:30 Unallocated time (20 min)**.  
4. Confirm teaching **360** / to plan **20**.  
5. Add a break; edit/remove via row menu.  
6. Set Between lessons to 5 minutes; confirm transitions appear; revert if desired.  
7. Undo / Redo a supported edit.  
8. Open Weekly view; confirm Friday exception still available.  
9. Do **not** expect structural double periods in Daily Schedules — those belong in Timetable later.

---

**Stop for ED2-07S-R2 owner acceptance.** Do not begin ED2-07C, ED2-07D, Timetable publication, or Finance.
