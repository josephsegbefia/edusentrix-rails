# ED2-07S-R1-H1 — Live Preview Synchronization and Calculation Integrity

**Status:** Ready for owner retesting  
**Date:** 2026-12-11  
**Scope:** `/workspace/school_week/schedules/new` live preview integrity (and shared editor preview contract)  
**Out of scope:** ED2-07C, ED2-07D, commit/push/deploy, owner DB resets

---

## Exact root cause

The day preview is a **single server-rendered** Turbo update. Timeline blocks and lesson packing come from `DayComposer` using `teaching_starts_at` / `teaching_ends_at` (TimePicker hidden fields that update live).

The summary strip (“Starts at / Ends at”), window minutes, and `TimeAllocationComponent` used `opens_at` / `closes_at`.

On quick-create those values were **static hidden fields** seeded once from the initial teaching times (`08:00` / `14:30`). Changing Lessons begin to `08:10` updated teaching fields and the timeline, but FormData still submitted stale `opens_at=08:00`. `fetchPreview` only filled opens/closes when missing, so it never overwrote the stale values.

Result matching the owner finding:

| Surface | Source | After 08:10 change |
|---|---|---|
| Timeline / period packing | `teaching_*` | Updated |
| Summary window / allocation / “To plan” | stale `opens_at`/`closes_at` | Stuck on 08:00–14:30 / 30 min |

This was **not** independent client-side timeline math. It was a dual-clock document contract.

---

## Corrections made

### Authoritative day envelope

- Added `Scheduling::EditorDocument.align_day_envelope`.
- When no arrival/dismissal-style activities extend outside the teaching window, `opens_at`/`closes_at` are forced to match `teaching_starts_at`/`teaching_ends_at`.
- Applied through `from_hash` / `blank`, so preview, create, and editor document parsing share one rule.
- Arrival/dismissal activities that start before / end after teaching preserve a wider envelope.

### Preview request reliability

- Create-mode JS now mirrors teaching times into opens/closes before every preview POST.
- Sequence identity is checked **after** reading the response body so older responses cannot overwrite newer state.
- Preview root exposes `data-preview-valid` and reconciliation attributes for Continue gating.

### Applicability / Continue gating

- Continue stays disabled until name, operating days, explicit scope (`all_levels` or specific levels), valid lesson window, and lesson duration are satisfied.
- Empty level selection is **not** treated as school-wide coverage.
- Verified: with All education levels unchecked and no levels selected, Continue is disabled; checking All education levels enables it after preview settles.

### Suggestions copy

- Weekdays, lesson times, duration, and transition fields are labelled as editable suggestions, not confirmed institutional records.

### Validation clarity

- Window errors now read: “the end time must be later than the start time” / “choose different start and end times”.
- Invalid windows do not call packing services (existing `EditorPreview` invalid short-circuit retained).
- Transition minutes validated to 0–60.

### Regression coverage

- `test/services/scheduling/editor_preview_reconciliation_test.rb` — full structured matrix with **intentionally stale** opens/closes, plus flexible and envelope-preservation cases.
- Browser / assertion updates for new copy and Continue gating.

---

## Calculation matrix results

All durations in minutes. Structured, no protected activities. Transitions only between consecutive periods.

| Start | End | Lesson | Transition | Periods | Teaching | Transitions | Unallocated | Result |
|---|---|---|---|---|---|---|---|---|
| 08:00 | 14:30 | 40 | 0 | 9 | 360 | 0 | 30 | Pass |
| 08:10 | 14:30 | 40 | 0 | 9 | 360 | 0 | 20 | Pass |
| 08:10 | 14:00 | 40 | 0 | 8 | 320 | 0 | 30 | Pass |
| 08:00 | 14:30 | 45 | 0 | 8 | 360 | 0 | 30 | Pass |
| 08:00 | 14:30 | 40 | 5 | 8 | 320 | 35 | 35 | Pass |
| 08:00 | 14:30 | 40 | 10 | 8 | 320 | 70 | 0 | Pass |

Flexible (`08:10`–`14:30`):

- Available teaching time: **380 minutes**
- No fabricated numbered periods
- No fabricated transitions

Owner reproduction (`08:10` / `14:30` / 40 / 0) in live browser:

- Window: **08:10–14:30**
- Lessons: **9**
- Teaching: **360**
- To plan: **20**
- Final period: **13:30–14:10**
- Allocation caption: **Scheduled day · 08:10–14:30 · 380 minutes**

Evidence: `docs/acceptance/ED2-07S-R1-H1/`

---

## Browser evidence

| File | What it shows |
|---|---|
| `01-form-lessons-begin-0810.png` | Lessons begin set to 08:10 via TimePicker |
| `02-preview-synced-0810.png` | Form + suggestion copy after change |
| `03-invalid-window-validation.png` | Invalid end-before-start handling surface |
| `04-preview-summary-timeline-allocation-0810.png` | Summary, allocation chart, and timeline all on 08:10 |
| `matrix_results.json` | Browser/API matrix pass record |

Isolated system browser test: `workspace_school_week_visual_r1_browser_test.rb` — **pass** (no owner DB writes for that run beyond the test DB).

---

## Quality gates

| Gate | Result |
|---|---|
| Preview reconciliation + editor preview + TimePicker component + visual R1 integration | **22 runs, 0 failures** (focused pack) |
| Answer validator / adaptive flow / school week message updates + reconciliation | **30 runs, 0 failures** |
| Visual R1 Selenium browser test | **1 run, 0 failures** |
| Zeitwerk | **OK** |
| Brakeman | **0 warnings** |
| Tailwind build | **OK** |
| Design tokens (`rake design_tokens:check`) | **OK (no drift)** |
| Full Rails suite | **585 runs, 5495 assertions, 0 failures, 1 intermittent Selenium timeout** on activity-preview wait under suite load (`workspace_school_week_visual_r1_browser_test`). Same test **passes in isolation** (8 assertions). Wait hardened to 40s with explicit capture. |

---

## Remaining limitations

1. **Create-mode envelope sync is intentional.** Lesson bounds are the school-day window until the visual editor adds activities that extend before/after teaching. Wider opens/closes without such activities are normalised away.
2. **Inter-period transitions** are still derived as free gaps classified `transition_reserve` and reclassified in the preview partial for display/allocation. Totals reconcile; a future cleanup could emit explicit transition intervals from `DayComposer` only.
3. **Field-level errors** for window problems appear in the preview alert (and questionnaire recovery field error). Inline errors under each TimePicker were not added, to preserve the approved layout.
4. **No commit / push / deploy** performed, per mandate.

---

## Stop point

Ready for owner retesting of ED2-07S-R1-H1. Do not proceed to ED2-07C or ED2-07D.
