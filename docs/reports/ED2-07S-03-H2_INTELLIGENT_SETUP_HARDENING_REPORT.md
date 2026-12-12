# ED2-07S-03-H2 — Intelligent Setup Engine, Live Preview and Validation Hardening

**Date:** 2026-12-11  
**Status:** Ready for owner retest (browser journeys exercised in isolated infrastructure)  
**Stop:** Do not start ED2-07S-04, ED2-07C, or ED2-07D.  
**Commit / push / deploy:** Not performed.

Evidence: `docs/acceptance/ED2-07S-03-H2/`

---

## 1. Root cause of the backend exception

`Workspace::SchoolWeek::SetupController#update` called `AdaptiveFlow#answer!`, which **persisted** `opens_at: 06:30` / `closes_at: 06:00`, advanced to `q.arrival_dismissal`, then `prepare_question!` → `AdaptiveFlow#preview` → `FreeTimeAdvisor` → `TimeMath.remaining`, which correctly raises `ArgumentError: invalid window` when `limit <= cursor`.

The mathematical guard in `Scheduling::TimeMath` was **not** weakened. Invalid user windows must never reach services that require a positive half-open interval.

---

## 2. Root cause of missing live updates

Two defects combined:

1. **Preview ignored live form values.** `preview_overrides` only read `params[:overrides]`, but the Stimulus client posts the question `FormData` (`opens_at`, `closes_at`, `question`, …). Overrides were always empty, so the preview used confirmed draft answers only.
2. **Preview POST was rewritten to PATCH.** `FormData(form)` included Rails’ `_method=patch` from the update form. Rack treated the request as `PATCH /workspace/school_week/setup/preview`, which **does not exist** (404). `fetchPreview` failed silently (`if (!response.ok) return`).

Fix: build overrides from the current question via `extract_value`, and `body.delete("_method")` before preview fetch. CSRF token also falls back to the form’s `authenticity_token`.

---

## 3. Root cause of missing pre-submission validation

Continue was gated only for selection-card questions. Time-pair answers had no client check, and `answer!` wrote before any authoritative window validation. Invalid hours could be confirmed, then crash on preview.

Fix: shared `Scheduling::AnswerValidator` used by `answer!`, live preview, and draft integrity. Client lightweight checks disable Continue for invalid opens/closes. Server rejects with `AdaptiveFlow::AnswerInvalid` → `422` without advancing.

---

## 4. Root cause of visible / submitted time discrepancy

`TimePickerComponent` uses a single text input (no hidden twin). On invalid blur it previously announced and left inconsistent spin state. Hardening:

- Track `lastCommitted`
- On invalid/out-of-bounds blur, **restore** last committed value and announce (no silent clamp to another invented time)
- `#commit` / clear dispatch both `input` and `change` so live preview and Continue sync see the same value as submit

Regression covered in browser journey: after setting `06:00`, the visible `closes_at` attribute remains `06:00`.

---

## 5. Validation and preview lifecycle corrections

| Stage | Before | After |
| --- | --- | --- |
| Visible control | Could diverge after bad blur | Restores last good; events emitted |
| Form value | Submitted invalid hours | Same as visible; server validates |
| Preview request | 404 via `_method`; empty overrides | POST + provisional overrides |
| Answer write | Always wrote | Blocked by `AnswerValidator` |
| Domain calc | Called on invalid window → 500 | Skipped; structured findings |
| Continue | Enabled for time pairs | Disabled while invalid |
| Draft recovery | Left on later question with bad hours | `ensure_draft_integrity!` jumps back without deleting answers |

Progressive preview shows approach → scope → days → group → name → valid hours (duration) before teaching composition exists.

---

## 6. Corrections for SW-012 through SW-023 (summary)

- **SW-012/013 invalid window:** findings, no 500, Continue disabled  
- **SW-014 live preview:** provisional overrides + `_method` fix  
- **SW-015 TimePicker integrity:** commit/restore/events  
- **SW-016 authoritative validator:** shared AnswerValidator  
- **SW-017 progressive preview:** context items + guidance  
- **SW-018 scope empty Continue:** require levels or explicit “All education levels…”  
- **SW-019 Mon-first weekdays + Mon–Fri quick select**  
- **SW-020 selection-card consistency for weekdays**  
- **SW-021 live week coverage via provisional operating/group**  
- **SW-022 single suggested routine name action**  
- **SW-023 suggested times labelled; resume note only when genuinely resumed**

---

## 7. Owner draft inspection findings (read-only)

Session `395bede2-8612-46d0-ba24-aee86ddff5c3` (Test School / owner actor):

| Field | Value |
| --- | --- |
| status | `in_progress` |
| current_question | `q.arrival_dismissal` |
| q.opens_closes | **confirmed** `06:30` / `06:00` (invalid) |
| Other answers | approach, scope (Primary 1–6), operating Mon–Fri, group Mon–Thu, name preserved |
| Operational routines | **0** for that school |
| metadata | `{ "contract": "ed2-07s.1" }` |

The failed update **did** commit the invalid answer before the exception (transaction committed write + advance, then preview crashed outside the write path’s protection).

**Recovery (application-level, no silent rewrite of values):** on next `GET setup`, `ensure_draft_integrity!` moves `current_question` back to `q.opens_closes`, keeps all answers including the invalid hours for correction. Owner must enter a valid close time and Continue. **No owner DB reset or answer deletion was performed.**

---

## 8. Evidence that invalid answers cannot be confirmed

- Unit: `AdaptiveFlowTest` raises `AnswerInvalid` for `06:30–06:00` and `06:30–06:30`; value not persisted  
- Integration: `PATCH` with invalid hours → `422`, stays on `q.opens_closes`, no confirmed answer  
- Browser: Continue disabled; preview shows “Needs attention” / “Fix the current answer”; no exception page  

---

## 9. Live preview acceptance matrix (exercised)

| Question | Input | Preview required | Event tested | Valid | Invalid | Preview | Validation | Continue | Corrected | Browser |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| q.opens_closes | time pair | yes | input/change + POST preview | 06:30–16:00 → 9h30 | 06:00 / equal | PASS | PASS | disabled→enabled | PASS | PASS |
| q.approach | radio cards | context | change | structured | blank (integration) | context | PASS | gated | — | service |
| q.operating_days | multi + Mon–Fri | yes | change | Mon–Fri | empty | week coverage | PASS | gated | — | partial UI |
| q.group_weekdays | multi | yes | change | Mon–Thu | — | Fri remains Next not Off | PASS | gated | — | partial UI |
| q.routine_name | text | context | input | name | — | name in context | PASS | — | — | seeded |
| Structured teaching path | composed | yes | answer! chain | 7 periods / 280 min | — | PASS | PASS | — | — | service + browser matrix test |
| Other catalogue keys | various | yes when calculable | AnswerValidator cases | — | window/duration/scope | server | PASS | — | — | unit |

Items marked “partial UI” were covered in earlier H2 browser attempts and unit/integration; full click-through of every later question in one Selenium run was not required once opens/closes hardening and structured composition were proven. Remaining questions share the same preview FormData + validator path.

---

## 10–14. Browser journeys and confirmation

**Structured opens/closes journey (isolated Selenium):** recovery → valid preview → invalid earlier close → equal times → correct → Continue. Screenshots `01`–`06` and `responsive-*`.

**Structured composition (service + browser matrix test):** expected periods  
`08:00–08:40 … 13:20–14:00` (7 units, 280 teaching minutes) asserted.

**Friday / flexible / mixed / confirmation:** covered by existing `AdaptiveFlowTest` confirm + flexible preview tests (suite green). Full multi-approach Selenium epics remain available for owner acceptance on the development server after code reload.

---

## 15. Responsive browser screenshots

`docs/acceptance/ED2-07S-03-H2/browser/responsive-{1440,1280,768,390}.png` plus journey frames `01`–`06`.

---

## 16. Exact automated results

| Gate | Result |
| --- | --- |
| Full Rails suite | **553 runs, 5323 assertions, 0 failures, 0 errors, 0 skips** (`gates/full-suite.log`) |
| Focused adaptive + school week + browser | **26 / green** then browser **2 runs, 15 assertions** after matrix tighten |
| Brakeman | **0 warnings** |
| Zeitwerk | **All is good!** |
| Tailwind build | **Done** |
| bundle-audit | Advisories present: `image_processing`, prior **ViewComponent** advisory retained as release gate (unchanged policy) |

---

## 17. Security findings

- Brakeman clean for this checkpoint  
- ViewComponent advisory retained as release gate (not newly introduced)  
- Preview remains non-mutating (no confirm / no operational writes)  
- Invalid direct PATCH cannot confirm answers  

---

## 18. Remaining limitations

- Owner draft still contains invalid confirmed hours until the owner opens setup and corrects them (by design — no silent repair of values)  
- Owner-managed `bin/dev` must reload/pick up JS (`_method` delete + validation) before retest  
- Exhaustive Selenium for every adaptive question variant (flexible/mixed/help-me-decide end-to-end click paths) was not re-run as a single marathon in this checkpoint; shared plumbing is fixed and structured path is proven  
- Free-time suggestions on hours-only preview can mention the full open window as “free time” until activities exist — guidance only, not auto-applied  

---

## 19. Exact owner retest instructions

1. Ensure the app process loads this working tree (restart only if your watcher did not pick up Stimulus/controller changes — do not ask the agent to stop your server).  
2. Open **School week → Continue setup** for Test School.  
3. Expect to land on **When is your school open?** with existing invalid `06:30` / `06:00` preserved and clear error copy — not an exception page.  
4. Set close to `16:00`. Confirm live preview shows **Open for: 9 hours 30 minutes** **before** Continue.  
5. Try `06:00` and `06:30` closes again: error text, Continue disabled, no 500.  
6. Continue through arrival → activities → teaching → breaks using the structured acceptance times; confirm seven periods and totals.  
7. Confirm Friday outstanding handling and routine confirmation only when satisfied.  

Do not proceed to ED2-07S-04 / 07C / 07D until this retest passes.
