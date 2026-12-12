# ED2-07S-R1 — Visual Daily Schedules Workspace

**Date:** 2026-12-11  
**Status:** Ready for ED2-07S-R2 owner acceptance  
**Stop:** Do not start ED2-07C, ED2-07D, solvers, subject/teacher assignment, or external AI.  
**Commit / push / deploy:** Not performed.

Evidence: `docs/acceptance/ED2-07S-R1/` (browser screenshots under `browser/`; owner draft notes in `OWNER_DRAFT_INSPECTION.md`)

---

## 1. Product pivot delivered

Primary School week UX is now the visual workspace:

1. **Hub** — selectable schedule cards, Daily / Weekly tabs, day-type chips, **New schedule**
2. **Quick create** — compact essentials form with live DayComposer preview → draft routine → editor
3. **Visual daily editor** — chronological timeline, activity picker, Add break, Combine periods, Settings, Useful tip, Undo/Redo, Save schedule, Save & make active
4. **Weekly / reuse** — weekly view, Friday exception draft, copy / archive / delete via ActionMenu
5. **Questionnaire demoted** — recovery only (`Resume unfinished draft` / `DraftConverter`); `setup#create` routes to visual new schedule

Domain engines retained: `DayComposer`, `FreeTimeAdvisor`, `DoublePeriodService`, `RoutineLifecycle`, `AnswerValidator`, `TimeMath`.

---

## 2. Implemented vs deferred

| Area | Status |
| --- | --- |
| Hub cards from real routines (no hardcoded Early childhood/Primary/JHS) | Implemented |
| Quick create → draft → editor | Implemented |
| Authoritative server preview (delete `_method`, sequence tokens) | Implemented |
| Chronological rows + selection combine | Implemented (no drag/resize) |
| Activity picker (assembly/break/meal/…) | Implemented |
| Undo/redo (client document snapshots) | Implemented |
| Friday exception draft (copy + flag late activities) | Implemented |
| Copy / archive / safe delete | Implemented |
| Questionnaire → editor conversion (never auto-activate) | Implemented |
| Drag/resize timeline | Deferred (R1) |
| Same-day hybrid structured+flexible in one routine | Deferred |
| ED2-07C/D, solvers, subject/teacher assignment, AI | Deferred |

---

## 3. Browser journeys exercised

Selenium journey (`test/integration/workspace_school_week_visual_r1_browser_test.rb`):

- Empty hub shows **New schedule**, not questionnaire CTA
- Quick create Primary schedule → editor
- Add break
- Invalid teaching window `06:30`–`06:00` via Settings (preview findings path)
- Recover close time and Save schedule
- Responsive hub captures at 1440 / 1280 / 768 / 390

Screenshots: `docs/acceptance/ED2-07S-R1/browser/01-*.png` … `08-hub-*.png`

Integration coverage also includes resume-draft conversion of invalid `opens_closes` questionnaire answers into a correctable draft editor document.

---

## 4. Gates

| Gate | Result |
| --- | --- |
| Focused scheduling + school week + R1 browser | **52 runs, 216 assertions, 0 failures** |
| Zeitwerk | Pass |
| Brakeman | 0 warnings |
| Tailwind build | Pass |
| bundler-audit | Known advisories retained as release gate: **ViewComponent** GHSA-8qw7-6phv-7q6p; also `image_processing` GHSA advisories (not introduced by R1) |

Full app suite not required to block R1 stop for R2; focused scheduling/editor/browser suite is green.

---

## 5. Owner draft protection

Known H2 draft `395bede2-…` inspected read-only earlier (invalid `opens_closes` 06:30/06:00). R1 does not write owner DB records, does not auto-activate converted drafts, and only converts on explicit **Resume unfinished draft**.

---

## 6. Stop for R2

ED2-07S-R1 implementation and verification are complete for acceptance. Next gate: **ED2-07S-R2**.
