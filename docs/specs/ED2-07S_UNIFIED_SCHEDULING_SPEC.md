# ED2-07S — Unified Scheduling Product Specification

**Status:** Approved (ED2-07S-01) — foundation ED2-07S-02; primary UX ED2-07S-R1 visual Daily Schedules (questionnaire ED2-07S-03 superseded as primary)  
**Date:** 2026-12-11  
**UI standard:** `.cursor/rules/edusentrix-ui-standard.mdc` (binding)  
**Supersedes:** Removed ED2-07B+ School Day Designer product assumptions (historical only); adaptive one-question flow as primary creation path  
**Foundation report:** `docs/reports/ED2-07S-02_FOUNDATION_REPORT.md`  
**Primary UX:** Visual hub + quick create + chronological editor (`ED2-07S-R1`)

---

## 1. Product boundaries

### EduSentrix Core (free)

Configure **how the school operates**:

- Operating days (all seven weekdays supported)
- Premises open/close
- Student arrival and dismissal
- Teaching hours / availability windows
- Named reusable day routines (optional)
- Optional predefined teaching periods
- Breaks, meals, custom and protected activities
- Guided intelligent routine setup, copy/reuse, assignment
- Daily/weekly visualization of school operation

Useful without Timetable purchase. Feeds Attendance, Teaching, Workforce later.

### EduSentrix Timetable (paid solution)

Configure **what is taught, when, by whom, where**:

- Subject requirements and allocations
- Teacher/room assignment
- Manual and freeform calendar scheduling
- Automatic generation and recommendations
- Versioning and publication
- Class/teacher timetable views

**Rule:** Core owns operating arrangements. Timetable must not duplicate them as a second source of truth.

---

## 2. Three ways of working — one foundation

| Mode | Administrator intent | Period requirement |
|------|----------------------|--------------------|
| **Structured** | Regular bell / reusable routines | Optional predefined teaching periods |
| **Flexible** | Variable lesson lengths/times | **No** numbered periods required |
| **Mixed** | Both within one institution | Per applicability scope — not a third engine |

Scheduling approach is **not** an irreversible school-wide switch. It may vary by campus, education level, class, shift, weekday, academic context and effective dates using existing institutional models plus routine assignments.

---

## 3. Actual time is authoritative

Every lesson/allocation must resolve to:

- Applicable day or date
- Start time and end time (local school clock)
- Class / teaching group
- Subject or learning activity
- Teacher and room where required

Structured lessons **may** reference a predefined period. Flexible lessons **must not** require one. Conflict detection uses **clock intervals**, never period IDs alone.

Half-open overlap: `start_a < end_b && end_a > start_b`. Adjacent end==next start is **not** an overlap. Transitions/travel are separate rules.

---

## 4. Optional school day structures

Approved numbered-period structures are **optional**.

Schools may enter manual Timetable workflows without completing a School Day wizard, provided required teaching availability and protected times are known or collected contextually.

- Missing teaching availability ≠ unrestricted availability
- Empty calendar space ≠ confirmed break or confirmed free teaching time
- Automatic generation requires verified inputs for the applicable approach

---

## 5. Core entry experience

**Navigation (recommended):** Academic setup → **School week** (plain English).  
**Hero framing:** “Explain how your school day works” — not “Create a subject timetable.”

Avoid separate competing pages for bell schedule, windows, and periods. One coherent guided + review experience; Timetable remains under Solutions → Timetable.

### Opening question

**“How does your school organize lessons?”**

| Choice | Guidance |
|--------|----------|
| We use regular teaching periods | Structured routine path |
| Our lesson times vary | Flexible path (no period numbering) |
| We use both | Mixed — configure structured groups first, then flexible scopes |
| I'm not sure — help me decide | Short decision help, then return to choice |

Mixed is introduced as **who follows which arrangement**, not as a separate product.

---

## 6. Adaptive interaction principles

- One meaningful question at a time (related fields OK when one answer)
- Selectable cards / radios / multi-select preferred
- Time pickers + short numeric/text where needed
- Live preview of timeline / metrics / findings
- Plain English only in customer UI
- **Not** the old 7-step wizard; **not** a chat-bubble UI; **not** one giant form
- Fixed-step `ModalWizard` is a **visual reference**, not the adaptive navigator

---

## 7. Adaptive question catalogue

**Answer provenance:** `confirmed` | `derived` | `suggested` | `reused` | `unknown` | `unanswered`. Suggestions never auto-confirm.

### Shared / week

| ID | Question | Type | Required | Preconditions | Skip / notes | Preview |
|----|----------|------|----------|---------------|--------------|---------|
| `q.approach` | How does your school organize lessons? | single | yes | — | — | Approach summary |
| `q.who_follows` | Who follows this school day? | campus + levels (+ class/shift if needed) | yes | — | Hide irrelevant levels | Scope chips |
| `q.operating_days` | Which days does your school normally operate? | multi weekday | yes | — | Suggest calendar teaching days; do not overwrite silently | Week strip |
| `q.same_routine` | Do all these days follow the same routine? | yes/no | yes* | structured or mixed structured branch | Skip if single day | — |
| `q.group_days` | Which days share this routine? | multi | yes | same_routine=no | Remaining days only | Week strip |
| `q.structure_name` | What would you like to call this school day? | text + suggestions | yes | group known | — | Title |
| `q.reuse_previous` | How should this day follow the previous routine? | exact / copy+changes / fresh | when remaining days after a ready group | — | — | Diff hint |

### Hours and presence

| ID | Question | Type | Required | Notes |
|----|----------|------|----------|-------|
| `q.school_open` | When does your school open? | time | yes | Premises |
| `q.school_close` | When does your school close? | time | yes | End after open; no overnight in v1 |
| `q.arrival_mode` | Do students arrive after the school opens? | same / after / later | optional | Progressive disclosure |
| `q.arrival_times` | When should students arrive? | time pair | if after | Not a lateness policy |
| `q.teaching_window` | When may lessons take place? | time pair or “same as school hours” | yes for flexible; structured uses lesson start/end | |
| `q.lessons_start` | When does your first lesson begin? | time + suggestion | structured | Suggest after morning activities |
| `q.lessons_end` | When should lessons finish? | time | structured | Teaching window end |
| `q.dismissal` | When should all students have left? | time / skip | optional | Must not exceed close unless hours change |

### Activities (structured + flexible protected)

| ID | Question | Type | Notes |
|----|----------|------|-------|
| `q.morning_activities` | Activities before lessons? | multi + none | Multiple / custom / repeats allowed |
| `q.morning_activity_times` | Set times for those activities | start + end/duration | Derive third value |
| `q.breaks` | When do students take breaks? | multi editor / none | Independent names/durations; fixed or after period |
| `q.meals` | Lunch or other meals? | multi editor / none | Protected |
| `q.closing_activities` | Activities after lessons? | multi + none | |
| `q.closing_activity_times` | Times for closing activities | editor | |

### Structured rhythm

| ID | Question | Type | Notes |
|----|----------|------|-------|
| `q.lesson_duration` | How long does a normal lesson last? | choice + custom | Illustrative choices, not jurisdiction standards |
| `q.transition` | Time between lessons? | none / duration | Reserved transition ≠ free time |
| `q.period_preference` | Desired number of lessons? | optional | Preference vs hard requirement |
| `q.double_periods` | ~~Combine any lessons into longer periods?~~ | ~~keep / combine / later~~ | **SUPERSEDED (ED2-07S-R2-H2):** structural doubles belong to Timetable; Core ignores combine answers |
| `q.gap_handling` | How to use remaining free time? | per gap | Feasible options only |

### Flexible-only

| ID | Question | Type | Notes |
|----|----------|------|-------|
| `q.flex_protected` | Protected times (lunch, assemblies)? | editor | |
| `q.flex_lesson_prefs` | Typical lesson lengths? | multi duration prefs | For generation later; not required for manual |
| `q.flex_ready_manual` | Confirm teaching hours for manual timetable | review | Proceed without periods |

### Review

| ID | Question | Type | Notes |
|----|----------|------|-------|
| `q.day_review` | Does this school day look right? | review + edit links | Then auto-progress remaining days |
| `q.week_review` | Review your school week | week overview | Confirm active routine set |

**Next-question selection:** first unanswered applicable key in DAG; edits revalidate dependents only; never silently drop unrelated confirmed answers.

---

## 8. Placement rules

| Kind | Example | Behaviour |
|------|---------|-----------|
| Fixed clock | Lunch 12:00–12:40 | Confirmed times; never auto-move |
| Relative | Break after Period 3, 20 min | Derive start from preceding confirmed sequence; recalculate when upstream changes |
| Flexible window | 15-min break in morning window | Only if engine can place+validate; else “decide later” |

Display names never control teachability — **classification** does (`ordinary_teaching`, `protected_non_teaching`, `transition`, `unallocated`, etc.).

---

## 9. Double periods

| Concept | Owner | Meaning |
|---------|-------|---------|
| Structural combined periods | Core routine | Adjacent ordinary units → one block; retain unit count |
| Subject double lessons | Timetable | Subject spans eligible adjacent units or flexible interval |

No merge across protected activities. Transition between units: explicit keep/remove policy. Never double-count minutes.

---

## 10. Visual experiences (product)

1. **Daily timeline** — chronological actual times  
2. **Time breakdown** — teaching / breaks / meals / transitions / free (reconcile to declared window)  
3. **Weekly progress** — ready / configuring / pending / not operating  
4. **Conflict visualization** — both activities, times, overlap duration, corrections  
5. **Weekly overview** — clock-aligned comparison of routines  

Prioritize the visual relevant to the current question.

---

## 11. Editing and confirmation

- Back, Continue, Save and exit, Resume, Edit previous, Save and return to review  
- Preview impact before applying structural changes  
- Protect fixed activities  
- Undo / reverse where safe  
- Lifecycle labels (user-facing): **Draft** → **Ready** → **In use** → **Replaced** → **Archived**  
- Confirmation for destructive actions via existing app confirm dialog  

Draft ≠ in-use operational routine. Changing a routine must not silently rewrite published timetables.

---

## 12. Acceptance scenarios (product)

**A Structured Mon–Thu** — expected 7×40 periods, 280 min, 20+30 free gaps, no overlap (see architecture for calculation).  
**B Relative vs fixed break** — after P3 moves with duration; fixed 10:00 stays.  
**C Friday copy+change** — Mon–Thu unchanged; lunch removed explicitly.  
**D Flexible** — lessons by clock only; no fabricated periods.  
**E Mixed teacher conflict** — 09:00–09:40 vs 09:30–10:30 → 10-minute hard conflict.  
**F Double period** — 80-min block, 2 units; no cross-break merge.  
**G History** — published times preserved after routine change.  

Also: multi-campus/level/shift, weekends, non-consecutive days, custom activities, no meals/morning activities, invalid hours, incomplete save, concurrent edits, cross-tenant deny, archival, manual without periods, generation blocked when inputs insufficient.

---

## 13. Out of scope for Core setup

Subject assignment, solver, publication, Leo/AI, ED2-07C/D implementation.
