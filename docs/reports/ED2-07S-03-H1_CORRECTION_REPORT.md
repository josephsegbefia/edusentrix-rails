# ED2-07S-03-H1 — Adaptive Setup Functionality & UI Corrections

**Status:** Ready for owner retesting  
**Date:** 2026-12-11  
**Evidence:** `docs/acceptance/ED2-07S-03-H1/`

---

## Issue register

| ID | Status | Summary |
|---|---|---|
| SW-001 | Fixed | Answer selection visual + form state |
| SW-002 | Fixed | Unconfirmed fabricated preview |
| SW-003 | Fixed | Time range / allocation mismatch |
| SW-004 | Fixed | Continue gated until required selection |
| SW-005 | Fixed | Neutral weekday state before operating days |
| SW-006 | Fixed | Compact horizontal answer cards |
| SW-007 | Fixed | Dense timeline rows |
| SW-008 | Fixed | Help-me-decide guidance flow |
| SW-009 | Fixed | Consistent overview continue / start actions |
| SW-010 | Fixed | Empty-state centred composition |
| SW-011 | Fixed | Monday-first Mon–Sun labels |

---

## SW-001 — Answer selection

### Root cause
Selected appearance depended only on the Stimulus `.is-selected` class. Native radio checking could succeed while the EduSentrix selected border/indicator stayed inactive if class sync lagged or failed. Setup also needed SelectionGroup wiring for consistent `change` handling.

### Correction
1. CSS: `.es-selection-card:has(.es-selection-card__input:checked)` mirrors `.is-selected` styles in `edusentrix-advanced.css`.
2. `selection_group_controller.js` refreshes all cards on group `change` and dispatches `selection-group:changed`.
3. Approach and related questions use `Ui::SelectionGroupComponent` with horizontal cards.
4. Approach answers are required server-side (`ArgumentError` if blank).

### Verification
- Design Studio: click cycles structured → flexible → mixed; purple border + filled check indicator appear; only one selected.
- Integration: radios, SelectionGroup, disabled Continue rendered on first question.
- Component test asserts label/`for`/id association.

**Browser-tested:** Design Studio compositions (authenticated setup blocked by OTP; owner draft preserved for live retest).

---

## SW-002 — Unconfirmed preview

### Root cause
`AdaptiveFlow#preview` always called `DayComposer` with defaults (`teaching_starts_at: "08:00"`, `ordinary_lesson_minutes: 40`). Composer filled **7 periods** when end time and period count were blank.

### Correction
- Preview returns `preview_state: "empty"` until approach (and recommendation if unsure) plus legitimate hours/teaching/windows/activities exist.
- DayComposer no longer invents a seven-period day when end time and desired count are both blank.
- Empty copy: “Your school day will appear here as you answer the questions.”
- Owner unfinished draft note shown when answers exist.

### Verification
- Automated: fresh session preview empty; no Period 1 on first setup HTML.
- Progressive hours-only preview shows open/close boundaries without invented periods.

---

## SW-003 — Time breakdown

### Root cause
Caption used interval span (08:00–12:40 = 280 min) while FreeTimeAdvisor used fallback opens/closes `07:00`–`16:00` (= 540 min), classifying the difference as free time.

### Correction
- Allocation window equals confirmed opens/closes or teaching bounds actually used.
- Gaps before free-time decision are `unconfigured`, not confirmed `free`.
- Legend omits zero categories; figcaption uses the same window total.
- Regression: teaching-only 08:00–12:40 ⇒ teaching 280, window 280, free 0, accounted == window.

### Verification
- Adaptive flow tests for reconciliation and Scenario A accounting.

---

## SW-004 — Continue validation

### Correction
- Continue rendered disabled until a required selection exists.
- `school-week-setup` Stimulus enables/disables from live radio/checkbox state.
- Server rejects blank approach / empty weekday sets.

### Verification
- Integration asserts disabled Continue on first question; blank approach → 422.

---

## SW-008 — Help me decide

### Correction
New guidance questions (same times, same duration, different groups) then `q.approach_recommend` with plain-English recommendation. Accept or choose another approach. Does not silently force structured.

### Verification
- Adaptive flow test: unsure → guidance → recommend structured → user may choose flexible.

---

## SW-005 / SW-011 — Week progress

### Correction
- Before operating days: all days `--pending` (“—”), not Off.
- Display order Monday→Sunday with Mon/Tue/…/Sun.
- Internal weekday numbers remain Sunday=0.

### Verification
- Integration: 7 pending days; Mon abbreviation present.
- Design Studio: Mon–Sun order with Now/Next/Off after operating days exist.

---

## SW-006 / layout / SW-007

### Correction
- Horizontal compact selection cards (icon beside copy).
- Denser timeline rows; period meta shows duration only.
- Preview card scroll contained; question remains primary.

### Verification
- Browser screenshots in `docs/acceptance/ED2-07S-03-H1/browser/`.

---

## SW-009 / SW-010 / overview cards

### Correction
- Unfinished draft: hero + empty state both “Continue setup”; no competing “Set up school week”.
- Fresh school: single “Set up school week” action.
- Empty state uses flex column + centred icon tile.
- Hint cards: clearer copy + calendar/clock/layers icons.

### Verification
- Integration overview continue consistency test.
- Owner draft inspected non-destructively: `status=in_progress`, `q.approach`, empty answers — **not modified**.

---

## Automated gates

| Gate | Result |
|---|---|
| Focused School week / adaptive / selection / foundation | 37 runs, 159 assertions, 0 failures |
| Full Rails suite | **542 runs, 5,269 assertions, 0 failures, 0 errors, 0 skips** |
| Brakeman | **0 warnings** |
| Zeitwerk | All is good |
| ViewComponent advisory | Retained as release gate |

Logs: `docs/acceptance/ED2-07S-03-H1/gates/`

---

## Draft preservation

Owner development DB (`127.0.0.1:55432`): one `in_progress` setup session at `q.approach` with empty answers. Not deleted, not reset, not overwritten.

---

## Remaining limitations

1. **Authenticated setup browser walkthrough** still requires owner OTP; Design Studio + integration/system-equivalent HTML/assertions cover selection markup and empty preview. Owner should retest `/workspace/school_week` → Continue setup.
2. Viewport matrix for the live setup route (1440/1280/768/390) should be confirmed by owner while signed in; Design Studio evidence captured at 1440 and 390.
3. Help-me-decide guidance is rule-based (three questions), not AI.

---

## Owner retest path

1. Open `/workspace/school_week` — expect **Continue setup** (unfinished draft).
2. Open setup — expect empty preview, pending week days (Mon–Sun), disabled Continue until a card is selected.
3. Select each approach; confirm visual selected state and Continue enables.
4. Choose “help me decide”; complete guidance; accept or override recommendation.
5. Enter days/hours/teaching; confirm preview grows only from real answers and totals reconcile.

Do not begin ED2-07S-04, ED2-07C, or ED2-07D.
