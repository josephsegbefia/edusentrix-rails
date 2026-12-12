# ED2-07S-R2-H1 — Premium Daily Schedules UI & UX

**Status:** Ready for owner retesting  
**Date:** 2026-12-11  
**Scope:** School week hub, quick-create, daily editor, activity modal, compact timeline, weekly view, secondary dialogs, Design Studio  
**Out of scope:** ED2-07C / ED2-07D · AI recommendation backends · questionnaire restore · migrations · commit / push / deploy · owner draft mutation

---

## 1. Initial visual and usability findings

Before this pass, School week was functionally correct (including R1-H1 preview sync) but visually uneven against the owner-approved compact editor:

| Area | Finding |
|---|---|
| Add activity modal | Footer Cancel / Add lived inside the scroll body with inline margin; crowded 3-column horizontal tiles with long descriptions; Break preselected on every open; numeric “after period”; no live effect line; no edit path |
| Timeline | Start and end stacked; marker-only identity; no row ActionMenu; selection felt table-like |
| Editor chrome | Equal-weight tool buttons; Undo / Redo / Save buried in card footer; one-off hint banner |
| Hub / create | Functional but sparse density vs approved compact references |

Baseline evidence: `docs/acceptance/ED2-07S-R2-H1/before/` (live hub/create plus R1 editor references).

---

## 2. Comparison with the four approved visual references

| Reference | Outcome |
|---|---|
| `docs/acceptance/school-week-pages-design/activity-dialog-desktop.png` | Modal rebuilt with proper header / scroll body / pinned footer. Tiles moved to stacked compact icon-above-label grid (plan mandate supersedes the older crowded horizontal tile density in that shot). |
| `docs/acceptance/school-week-pages-design/after-editor-daily-1440.png` | Editor chrome, tools hierarchy, summary metrics, and sticky Undo / Redo / Save strip aligned to this composition. |
| Compact timeline direction from plan | Single-line `08:10–08:50` ranges, category icons, duration, quieter selection, row ⋯ menu. |
| Owner “Primary — Regular school day” draft constraints | Scheduling math unchanged; synthetic tests only touch isolated test DB. |

After evidence: `docs/acceptance/ED2-07S-R2-H1/after/` and `…/browser/`.

---

## 3. School week overview refinements

- Heading copy: **School week** / “Manage how your school day runs.”
- **New schedule** remains a single clear primary (header always available when the actor can manage).
- Schedule cards tightened (padding, hover / focus / selected).
- Copy action renamed **Copy as draft** with an explicit confirm that confirmed routines are never overwritten.
- Discard / archive confirms retain EduSentrix confirm dialog patterns.

---

## 4. Quick-create refinements

- Section hierarchy clarified: Details → who → School days → Lesson times.
- Approach card copy tightened (“Same length for each lesson.” / “Lesson lengths can vary inside the day.”).
- Create preview timeline uses the same single-line range + icon treatment.
- Continue gating and H1 preview envelope sync preserved (`align_day_envelope`, `syncDayEnvelope`, `data-preview-valid`).

---

## 5. Daily editor refinements

- Custom chrome: back link, title, campus · levels · days context, draft / unsaved status.
- Tools hierarchy: primary **Add activity**, secondary **Add break**, ghost **Combine periods**, text **Settings**.
- Selection count for teaching periods; Combine enabled only for adjacent units.
- Sticky action strip: Undo / Redo / status / **Save schedule**.
- **How to use** sheet lists only real editor actions.
- Lesson times aside tightened; flexible schedules hide irrelevant period fields.

---

## 6. Timeline refinements

`Ui::ScheduleTimelineComponent` now renders:

`[select] | 08:10–08:50 | icon + marker | Label | 40 min | ⋯`

- Tabular single-line ranges; quieter checkboxes; lighter transition / free-time rows.
- Row ActionMenu for Edit / Remove (activities), Split (combined), Add activity (unallocated), Combine with next (teaching).
- Activities + combined units passed through from editor / preview turbo stream so menus stay wired after live preview refresh.

---

## 7. Activity modal redesign

- `Ui::DialogComponent` with `appearance: :form` and **`dialog.with_footer`**.
- Title / description: **Add activity** / “Choose what happens and when it should take place.”
- Stacked SelectionCards, 4-column desktop grid (SelectionGroup clamp raised to 4), descriptions omitted in the picker.
- **Add activity** opens with no type selected; primary disabled until valid.
- **Add break** opens the same dialog with Break preselected and details revealed.
- Details: Name → When (after period / fixed time) → period `<select>` from live preview → duration → live effect line.
- Fixed placement: Starts + Duration, Ends derived.
- Shared Stimulus path for create / break / edit / remove.
- Scoped CSS under `.es-activity-picker-host` / `.es-activity-picker` (body scrolls; header/footer pinned).

---

## 8. Other dialog refinements

- Copy-as-draft confirm copy clarifies draft creation without overwrite.
- Discard / archive continue to use shared confirm dialogs (padding / footer already match the platform confirm pattern).
- Activity modal footer padding scoped so unrelated dialogs are not loosened.

---

## 9. Weekly calendar refinements

- Non-operating days labelled and visually muted (`is-off`).
- Teaching start/end preferred over open/close for chip hours.
- Customize Friday copy clarifies a shorter/longer day without restarting setup.
- Weekly editor tab still reuses the same routine document (no full setup restart).

---

## 10. Editor assistance refinements

- Dismissible combine hint (localStorage-keyed) retained.
- **How to use this editor** sheet added (open / close via Stimulus).
- Live effect preview inside the activity modal.
- Plain-English validation alert for incomplete custom names / timing.

---

## 11. Save, undo and redo states

- Sticky strip keeps Undo / Redo / dirty status / Save visible while scrolling the day plan.
- Dirty status mirrored in chrome and sticky strip (`Unsaved changes` / `All changes saved`).
- History push / undo / redo paths unchanged in behaviour; Add break now goes through the modal commit path (R1 browser test updated).

---

## 12. Microinteraction improvements

- Quieter teaching checkboxes (opacity until hover / focus / checked).
- Selection count appears when periods are selected.
- Activity tiles compact stacked layout with corner indicator.
- Sticky save strip uses light blur / elevation consistent with EduSentrix surfaces.
- ActionMenu item actions no longer overwrite `action-menu#activate` (combined Stimulus actions).

---

## 13. Responsive evidence

Captured at **1440 / 1280 / 768 / 390** in isolated browser test:

| File | Viewport |
|---|---|
| `browser/03-editor-1440.png` | 1440 |
| `browser/08-editor-1280.png` | 1280 |
| `browser/08-editor-768.png` | 768 |
| `browser/08-editor-390.png` | 390 |
| `browser/04–06-activity-modal-*.png` | Modal states @ 1440 |
| `after/hub-live-1440.png` | Live hub (Sunrise empty) |
| `after/quick-create-live-1440.png` | Live create |

Activity tiles collapse to 2 columns on small screens via scoped CSS.

---

## 14. Accessibility verification

**Browser-tested**

- Dialog open / close; Add disabled until type chosen.
- Row ActionMenu keyboard trigger still uses shared `action-menu` controller.
- Focusable sticky Save / Undo / Redo / How to use controls.

**Verified in markup**

- Dialog `aria-labelledby` / description wiring retained.
- Timeline selection labels include screen-reader text.
- Confirm dialogs keep destructive confirm conventions.

**Not exhaustively soak-tested:** full keyboard-only tour of every weekly chip and every ActionMenu item in the live owner draft (owner retest item).

---

## 15. Shared components reused

`Ui::DialogComponent`, `Ui::SelectionGroupComponent`, `Ui::SelectionCardComponent`, `Ui::ActionMenuComponent`, `Ui::TimePickerComponent`, `Ui::ButtonComponent`, `Ui::CardComponent`, `Ui::PageHeaderComponent`, `Ui::WeekProgressComponent`, `Ui::TimeAllocationComponent`, `Ui::OverlapCalloutComponent`, `Ui::IconComponent`, `Ui::EmptyStateComponent`, confirm dialogs.

---

## 16. New components and justification

No parallel feature component library. Extensions only:

| Change | Why |
|---|---|
| `SelectionGroup` columns clamp 1–4 | Activity picker needs 4 desktop columns without a one-off grid |
| `ScheduleTimelineComponent` API (`activities`, `combined_units`, icons, menus, single-line range) | Compact editable timeline required by plan |
| `WeekScheduleComponent` empty/off + teaching hours polish | Weekly density / non-operating clarity |
| `ActionMenu` merges item `data-action` with activate | Row menus must run editor actions and still close |

---

## 17. Design Studio updates

`app/views/design_studio/sections/_compositions.html.erb` now demos:

- Compact editable timeline with transition + unallocated rows
- Sticky save strip + dismissible hint
- Flexible teaching window timeline
- Add activity modal with stacked tiles and footer

---

## 18. Functional browser journeys

Isolated test DB only (`WorkspaceSchoolWeekR2H1BrowserTest`):

1. Hub copy “Manage how your school day runs.”
2. Quick-create → Continue to editor (08:10–14:30 / 40 / 0)
3. Editor chrome, sticky save, How to use
4. Add activity modal empty → Meal → Add to schedule
5. Add break preselect → commit
6. Responsive captures 1280 / 768 / 390

R1 visual browser journey updated for modal Add break / Add activity and hardened against stale button nodes — **pass**.

Owner draft was **not** opened for destructive confirmation.

---

## 19. Exact automated results

| Gate | Result |
|---|---|
| Full Rails suite | **589 runs, 5521 assertions, 0 failures, 0 errors, 0 skips** |
| R2-H1 browser test | **1 run, 15 assertions, pass** |
| R1 visual browser + R2-H1 browser (paired) | **2 runs, 23 assertions, pass** |
| Timeline + selection component tests | **8 runs, pass** |
| School week integration + visual R1 integration | **16 runs, pass** (focused pack earlier) |
| Zeitwerk | **OK** |
| Brakeman | **0 warnings** |
| Design tokens check | **OK (no drift)** |
| Tailwind build | **OK** |
| Bundle audit | **Existing tracked advisories** (image_processing, view_component, etc.) — not introduced by this UI pass |

Logs: `docs/acceptance/ED2-07S-R2-H1/gates/`.

---

## 20. Security findings

- Brakeman: **0 warnings**.
- No new endpoints with broadened auth; school-week tenant guards unchanged.
- Activity mutations remain client-document → authenticated preview/save paths.
- Bundle audit advisories pre-exist; no new dependency added for this checkpoint.

---

## 21. Owner draft preservation

- No migrations, no DB reset, no questionnaire restore.
- Synthetic browser tests used isolated org/school (`R2-H1 Isolated School`) on `edusentrix_rails_test`.
- Live Sunrise Academy session was used only for non-destructive hub/create screenshots; owner **Primary — Regular school day** draft was not confirmed, discarded, or rewritten by this agent.

Calculation baseline (unchanged domain math): **08:10–14:30 / 40 / 0 → 380 window minutes / 9 periods / 360 teaching / 20 unallocated / last period ends 14:10.**

---

## 22. Remaining limitations

1. **Rename / Adjust** as separate row actions are not distinct menu items — Edit covers rename + timing via the shared modal.
2. **Conflict/overlap hard-block** in the modal relies on preview findings after commit rather than a full client-side overlap solver before submit.
3. **Owner draft on Sunrise** was empty in the live browser session used here; owner should retest against the preserved Primary draft in their environment.
4. **ActionMenu trigger** still exposes an accessible name; visually icon-only via CSS in the timeline.
5. Bundle audit dependency advisories remain tracked platform items, unrelated to this UI polish.

---

## 23. Exact owner retest instructions

1. Sign in as Ama School Owner on the school that still holds **Primary — Regular school day** (08:10–14:30, 40, 0, Primary 1–6, Mon–Fri). Confirm draft values unchanged.
2. Open School week — confirm heading copy and New schedule.
3. Open the draft editor — confirm chrome context line, tool hierarchy, sticky Undo / Redo / Save, How to use.
4. Confirm timeline shows single-line ranges, icons, durations, quieter checkboxes.
5. **Add activity** — no type selected; Add disabled; choose Meal; see effect line; add; appears on timeline.
6. **Add break** — Break preselected; commit Morning break; relative recalculation still intact when lesson times change.
7. Edit a break from the row ⋯ menu; Save schedule; Undo / Redo still work.
8. Weekly tab — non-operating days readable; Customize Friday still creates an exception draft without wiping the source.
9. Copy as draft — confirm dialog; original unchanged.
10. Resize 1440 → 768 → 390 — modal tiles and timeline remain usable.
11. Optional: Design Studio compositions section for the activity modal and compact timeline demos.

---

## Stop point

Ready for owner retesting of **ED2-07S-R2-H1**.  
Do not proceed to ED2-07C / ED2-07D. No commit / push / deploy performed.
