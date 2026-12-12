# ED2-07S-R2-H2 — Period Selection Integrity & Timeline Refinement

> **SUPERSEDED (same checkpoint):** Owner later approved removing structural period combination from Daily Schedules entirely. See `ED2-07S-R2-H2_RESPONSIBILITY_SEPARATION_REPORT.md`. This report remains as historical evidence of the selection-defect investigation; multi-period selection/combine is no longer a Core product requirement.

**Status:** Superseded by responsibility separation  
**Date:** 2026-12-12  
**Scope:** Daily schedule editor period selection, combine/clear/undo/redo, timeline visual refinement, unallocated interval display  
**Out of scope:** ED2-07C / ED2-07D · questionnaire · migrations · commit / push / deploy · owner draft mutation / confirm / reset

---

## 1. Owner acceptance finding

After ED2-07S-R2-H1, owner retesting on **Primary — Regular school day** (08:10–14:30, 40 min lessons, 0 transitions, Primary 1–6, Mon–Fri) found:

1. Selecting a teaching period selected momentarily, then automatically deselected — blocking multi-period selection and Combine periods.
2. Timeline presentation still below the approved premium direction (native-looking checkboxes, redundant purple marker dots, heavy ⋯ buttons, sparse duration alignment).
3. Teaching window ends at 14:30 but the timeline stopped at 14:10 with no visible 20-minute unallocated interval.

---

## 2. Exact root cause of automatic deselection

**Root cause:** period checkboxes lived inside the editor `<form>` that listens for `change` / `input` → `daily-schedule-editor#onFormChange` → `queuePreview` → Turbo Stream replacement of `#school-week-editor-preview`.

Selecting a checkbox therefore:

1. Toggled `checked` in the DOM.
2. Bubbled a `change` event to the form.
3. Queued a live preview fetch.
4. Replaced the entire timeline DOM with a fresh render where checkboxes were unchecked again.

This was **not** double-toggle / row-click race / CSS-only. Competing selection state came from DOM replacement wiping unnamed/named checkbox state while the controller had no durable in-memory selection source of truth.

Evidence path: Stimulus `onFormChange` → `fetchPreview` → `Turbo.renderStreamMessage` replacing `_timeline.html.erb`.

---

## 3. Selection-state corrections

| Change | Detail |
|---|---|
| Source of truth | In-memory `this._selectedUnits` (`Set` of stable `period_unit` integers) on `daily_schedule_editor_controller` |
| Transient filter | `isTransientEditorInteraction` ignores period select + activity-picker fields so selection never queues preview or marks dirty |
| Unnamed checkboxes | Timeline selects intentionally omit `name` so they are not form/document data |
| Restore after preview | `restoreSelection()` re-applies checked state + row classes after Turbo stream / HTML preview updates; drops units that no longer exist (never silent remap) |
| Visual state | `is-selected` + `es-schedule-timeline__item--selected` |
| Clear selection | Visible **Clear selection** when any periods are selected |
| Combine gating | Enabled only for ≥2 consecutive, temporally adjacent teaching units still present in the timeline |
| Dirty status | Selecting / clearing periods alone does **not** set unsaved state |

---

## 4. Persistent multi-selection evidence

Isolated browser journey (`test/integration/workspace_school_week_r2_h2_selection_browser_test.rb`) on equivalent draft:

| Step | Result |
|---|---|
| Select Period 1; wait for preview settle | Remains selected; draft stays clean |
| Select Period 2 | Both remain selected; Combine enabled |
| Deselect Period 1 | Only Period 2 selected |
| Reselect Period 1 | Both selected again |
| Keyboard/focus click Period 3 + Clear | Works; Clear clears all |
| Open/close activity modal | Eligible 1+2 selection preserved |
| Queue delayed preview | Eligible selection restored onto new DOM |

Screenshots:

- `docs/acceptance/ED2-07S-R2-H2/before/owner-timeline-finding.png` — owner H1 finding (deselect / marker dots / missing unallocated)
- `docs/acceptance/ED2-07S-R2-H2/browser/02-period1-selected-1440.png`
- `docs/acceptance/ED2-07S-R2-H2/browser/03-periods-1-2-selected-1440.png` (**2 periods selected**, soft row tint)
- `docs/acceptance/ED2-07S-R2-H2/browser/09-selection-after-modal-1440.png`
- `docs/acceptance/ED2-07S-R2-H2/browser/10-selection-after-preview-1440.png`

---

## 5. Combine, split, undo and redo verification

Acceptance baseline Periods 1–2:

- 08:10–08:50 + 08:50–09:30 → combined **08:10–09:30**, **80 min**, two original units
- Teaching total remains **360 min**
- Unallocated remains **20 min** (To plan)
- Undo restores separate periods; Redo restores the combined block
- Non-adjacent 1+3: Combine disabled + contextual hint

Screenshots:

- `docs/acceptance/ED2-07S-R2-H2/browser/05-combined-block-1440.png`
- `docs/acceptance/ED2-07S-R2-H2/browser/06-undo-split-1440.png`
- `docs/acceptance/ED2-07S-R2-H2/browser/07-redo-combined-1440.png`
- `docs/acceptance/ED2-07S-R2-H2/browser/08-incompatible-selection-1440.png`

Server-side combine/split rules in `Scheduling::DoublePeriodService` unchanged (rejects protected barriers / non-adjacent units).

---

## 6. Timeline visual refinements

Preserved H1 premium chrome (sticky Undo/Redo/Save, activity modal, navigation) while refining the Daily timeline only:

| Item | Before (H1 retest) | After (H2) |
|---|---|---|
| Selection | Generic native feel; named inputs in form | Shared `es-checkbox` / `es-check`; unnamed; restrained selected-row tint |
| Category marker | Icon + separate purple **dot** under icon | Slim category **accent** + icon (marker removed) |
| Spacing | Tall rows / wide empty mid-band | Slightly more compact rows; duration + ⋯ as a right-hand trail group |
| Action menus | Filled violet soft buttons | Ghost / icon-only ActionMenu with quiet hover/focus |
| Heading | “N blocks” | “N lessons · M blocks” (teaching vs total intervals) |
| Transitions / free | Same weight as lessons | Lighter, more compact treatment |

Key files:

- `app/components/ui/schedule_timeline_component.rb`
- `app/assets/stylesheets/edusentrix-workspace.css` (`.es-week-design .es-schedule-timeline*`)
- `app/components/ui/action_menu_component.rb` (`trigger_variant: :ghost`, `icon_only`)
- `app/views/workspace/school_week/routines/edit.html.erb` (Clear selection + combine hint)

---

## 7. Unallocated interval representation

**Why it was missing:** FreeTimeAdvisor already returned the trailing gap (`short_fragment` / `genuine_free`), but the editor timeline partial only merged `transition_reserve` gaps into the visible interval list. Trailing unconfigured time stayed in the allocation summary (“To plan: 20 min”) without a timeline row.

**Fix:** `_timeline.html.erb` and create `_preview.html.erb` now merge non-transition free gaps as classification `unallocated` / label **Unallocated time**, with subtle free-tone styling and optional “Add activity here” action. Heading distinguishes lesson count from total blocks (e.g. **9 lessons · 10 blocks**).

Verified in isolated browser body text and screenshot `browser/01b-unallocated-row-1440.png` / `after/unallocated-row-1440.png`: `14:10–14:30`, **Unallocated time**, `20 min`, teaching **360**, heading **9 lessons · 10 blocks**.

---

## 8. Before-and-after screenshots

| Path | Content |
|---|---|
| `docs/acceptance/ED2-07S-R2-H2/before/owner-timeline-finding.png` | Owner H1 finding |
| `docs/acceptance/ED2-07S-R2-H2/browser/01-editor-baseline-1440.png` | Refined baseline + unallocated counted |
| `docs/acceptance/ED2-07S-R2-H2/after/multi-select-1440.png` | Persistent Period 1+2 selection |
| `docs/acceptance/ED2-07S-R2-H2/after/combined-block-1440.png` | Combined 08:10–09:30 / 80 min |
| `docs/acceptance/ED2-07S-R2-H2/after/selection-after-preview-1440.png` | Selection survives preview refresh |

---

## 9. Exact regression results

| Gate | Result |
|---|---|
| Timeline component tests | **4 runs, pass** (`gates/component-timeline.txt` / focused log) |
| Scheduling foundation (combine/split/historical) | Included in focused pass |
| R2-H2 selection browser test | **1 run, 32 assertions, pass** (`gates/browser-selection.txt`; includes unallocated row capture) |
| Focused pack (component + foundation + R2-H1 + R2-H2 browsers) | **23 runs, 126 assertions, 0 failures** (`gates/focused-tests.log`) |
| Full Rails suite | **591 runs, 5511 assertions, 0 failures, 1 error** (`gates/full-test-suite.log`) |
| Full-suite error | `WorkspaceAcademicRefreshBrowserTest` Selenium `StaleElementReferenceError` once under parallel load (unrelated to school-week selection). Isolated re-run: **1 run, 471 assertions, pass** (`gates/academic-refresh-rerun.log`) |
| Brakeman | **0 warnings** (`gates/brakeman.txt`) |
| Zeitwerk | **All is good!** (`gates/zeitwerk.txt`) |
| Design tokens | **OK (no drift)** (`gates/design-tokens.log`) |
| Tailwind build | **Done** (`gates/tailwind.txt`) |
| Git diff inventory | Captured (`gates/git-diff-stat.log`, `gates/git-diff-inventory.log`) — not committed |

Root-cause regression coverage: browser test asserts selection persists after settle/preview, multi-select, dirty flag unchanged on select-only, combine/undo/redo, incompatible hint, modal open/close, unallocated text.

---

## 10. Owner draft preservation

- No owner DB writes, confirms, resets, or draft edits.
- No migrations, process restarts, commit, push, or deploy.
- Automated/browser work used isolated org/school (`R2-H2 Isolated School`) on `edusentrix_rails_test` only.
- Owner **Primary — Regular school day** draft left untouched for retesting.

---

## 11. Remaining limitations

1. Combine eligibility in the client checks consecutive units + abutting clock times; server `DoublePeriodService` remains authoritative for protected barriers.
2. `fetchPreview` uses a `setTimeout(0)` only to re-bind selection after Turbo stream DOM apply — selection itself no longer triggers preview.
3. Unrelated academic-refresh Selenium flake observed once under full parallel suite load; isolated re-run passed.
4. Further activity-modal / weekly polish remains out of this H2 scope.

---

## 12. Stop for owner retesting

Ready for owner retesting of **ED2-07S-R2-H2** on the preserved Primary draft:

1. Select Period 1 — remains selected.
2. Select Period 2 — both remain selected; Combine enabled.
3. Combine → 08:10–09:30 / 80 min; teaching 360; unallocated 20.
4. Undo / Redo.
5. Confirm timeline shows **14:10–14:30 Unallocated time**.

Do **not** proceed to ED2-07C or ED2-07D until owner acceptance of H2.
