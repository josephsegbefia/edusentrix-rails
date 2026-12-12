> **SUPERSEDED — ED2-07B+ RESET (2026-12-11)**  
> Owner authorized complete removal of the previous School Day implementation.  
> This document is historical only. It is **not** a requirement for any replacement feature.  
> Replacement School Day work requires a separate owner-approved specification.  
> See `docs/reports/ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`.

# ED2-07B+ R2 — Intelligent School Week Designer

**Checkpoint:** R2 adaptive week setup supersedes the mandatory seven-step guided wizard.  
**Status:** Implemented for owner acceptance. Not committed / not pushed / not deployed.  
**Date:** 2026-12-11

---

## 1. Existing implementation assessment

Retained the canonical School Day Structure domain (structures, revisions, activities, assignments, effective resolver, templates, planning engine, OperatingWindow, R1 validation/recovery).

R2 adds an orchestration layer on `school_day_guided_sessions.answers` / `metadata` (`experience: week_v1`) — **no new tables**.

Legacy R1 sessions remain openable via `GuidedQuestionnaire` when `experience` is absent.

---

## 2. Reused and replaced components

| Reused | Replaced / superseded |
| --- | --- |
| Structure / Revision / Activity models | Rigid 7-step wizard as primary UX |
| ActivityCatalogue, TimeMath, OperatingWindow | Fixed step order in new sessions |
| PlanningEngine (optional exploration) | Mandatory candidate generation as primary path |
| Designer, templates, assignments | — |
| R1 hours/activities Stimulus (legacy sessions) | New week one-question UI for `week_v1` |
| Confirmation dialog patterns | — |

**New:** `SchoolDay::WeekSetup::{Orchestrator,AdaptiveFlow,QuestionCatalog,LegacyCompat}`, `DayComposer`, `DoublePeriodService`, `show_week` + question partials, week Stimulus controllers, week CSS.

---

## 3. Adaptive question flow

Deterministic next-question selection from confirmed answers (`AdaptiveFlow`). Skips irrelevant branches (no morning activities → no times; no lunch → skip; all days same routine → one group). Provenance tracked as confirmed / suggested / reused.

---

## 4. Weekly setup orchestration

`WeekSetup::Orchestrator` manages operating days, day groups, active group, question history, composition, findings, draft persistence, Friday/remaining-day progression after day review.

---

## 5–8. Activities, breaks/meals, periods, double periods

- Multiple morning/closing activities including custom and repeated types.
- Independently timed breaks and meals (protected).
- `DayComposer` places ordinary periods in contiguous free intervals (Scenario A verified in tests).
- `DoublePeriodService` merges/splits adjacent units; rejects cross-break merges; preserves period-unit count (Scenario B verified).

---

## 9–10. Real-time guidance, safe editing, drafts

Server recomposes and validates on each answer. Overlaps and dismissal-after-close produce blocking findings with plain-English messages. Save and exit / resume via session persistence. Edit previous questions via `edit_step`. Back/Continue footer on week UI.

**Note:** Full client-side SDD-002 stale-error clearance for every field is improved for week dismissal flow (server clears findings on correction). Legacy R1 Stimulus clearance retained for legacy sessions.

---

## 11. Owner session disposition — `718c9214-0886-40ce-998c-7d3530ad061e`

- **Not deleted.**
- Remains R1-shaped unless already `experience: week_v1` (legacy show + `GuidedQuestionnaire` path).
- `LegacyCompat` modes: `week_native` | `retain_readonly` | `retain_resume_legacy` | `import_review`.
- Readiness investigation ([Investigate ED2-07B+ R2 readiness](04e57d14-ccb5-49a1-b727-8bedff1705f7)) aligns with R1 replay: session at `candidates` with answers intact; treat as **one implicit week group** if imported later (`teaching_days` → `operating_days`).
- **Confirmed (do not invent replacements):** name/scope/`teaching_days`; activity window 07:30–14:30; assembly on @ 07:45; lunch on @ 12:00; 10×40 lessons; 5-minute transitions; 2×15 breaks; selected objectives.
- **Not confirmed (suggested only — must not become requirements):** assembly/lunch **durations** absent in answers → engine historically suggested 20m/40m with `duration_source: "suggested"`. `LegacyCompat` / import must keep that distinction.
- Development DB inspection was blocked here by pending owner-managed migrations; open the session URL on the owner DB to confirm the live disposition.
---

## 12. Friday automatic progression

Verified in `WeekSetup::OrchestratorTest`: after Mon–Thu day review, session advances to `reuse_previous` with Friday as the configuring group; Mon–Thu draft preserved as `ready`.

---

## 13. Weekly review and approval

Week review UI lists ready groups, who follows them, and Edit links (including Who follows → resolves SDD-014/017 for week path).

**Deferred:** transactional multi-structure approval batch from week review (still uses existing structure approval after drafts are materialized). Materializing week groups into Structure drafts/approval is the next acceptance slice if owner prioritizes it before browser sign-off.

---

## 14. Visual experience

Two-column week layout: question card + live timeline preview; weekly day status strip; Modern Violet / existing card patterns; responsive stacking under 960px / 640px. Not a chat bubble UI.

---

## 15. Plain-English review

Customer-facing copy uses school language (school open/close, lesson length, free time, time between lessons). Engineering terms kept in services/docs.

---

## 16. R1 defect disposition register

| ID | Disposition |
| --- | --- |
| SDD-002 | Superseded on week path by findings recompute; legacy Stimulus retained |
| SDD-009–013 | Addressed in week multi-activity / breaks / meals / placement |
| SDD-014–017 | Week review Edit + scope section |
| SDD-018–024 | DayComposer metrics, transitions vs free time, gap questions, overlap explanations |
| R1 recovery / stale candidates / review | Preserved for legacy sessions |

---

## 17. Timetable integration

No auto-projection to TimeSlots. Approved structures remain authoritative. Double-period metadata ready for future snapshot versioning. Hybrid solver not implemented (paused ED2-07C/D).

---

## 18. Browser verification

**Unverified in this agent environment** (no interactive owner browser run against owner DB). Owner local commands:

```bash
env -u BUNDLE_PATH bin/rails server
# Sign in → School day → Start school week setup
# Walk Scenarios A–G at desktop, tablet, and 390px
```

Do not treat browser scenarios as passed.

---

## 19. Exact regression and security results

| Gate | Result |
| --- | --- |
| School day services + guided/structures integration | **63 runs, 306 assertions, 0 failures/errors/skips** |
| R2 focused (composer, double period, orchestrator, guided flow/validation) | **13 runs, 127 assertions, green** |
| Zeitwerk | All good |
| Brakeman (Ruby API) | 0 filtered warnings (re-run in owner env to confirm) |
| Full suite | **Not claimed green** — run locally; expect browser env constraints as in R1 |
| ViewComponent advisory | Still a release gate |

Assertion-count drop vs older 5176 figure: driven by suite selection / browser isolation, not intentional coverage removal of school-day domain tests (63 domain-related runs remain green here).

---

## 20. Migration requirements

**None for R2 orchestration** (JSON answers/metadata only).  
Owner still has pending unrelated migrations on development DB; do not apply without owner authorization.

---

## 21. No-fake-data verification

No fabricated operational structures/sessions written to owner data. Tests use isolated `build_org_graph!` records.

---

## 22. Owner review URLs

- Start: `/workspace/school_day/guided_sessions/new`
- Active week session: `/workspace/school_day/guided_sessions/:id` (renders `show_week` when `experience=week_v1`)
- Legacy owner session: `/workspace/school_day/guided_sessions/718c9214-0886-40ce-998c-7d3530ad061e`
- Structures / designer / templates unchanged under `/workspace/school_day/...`

---

## 23. Remaining limitations and blockers

1. Week → Structure draft materialization / multi-approve from week review incomplete.
2. Leo integration boundary prepared (deterministic only); no live AI.
3. Undo stack for period edits is limited (edit previous question + recomposition).
4. Browser Scenarios A–G need owner execution.
5. Full suite + dependency audit + Tailwind/design-token gates for formal release still owner-side.
6. ED2-07C/D remain paused.

---

## Implementation notes

- Free Core: no timetable/intelligence subscription required for week setup.
- Primary entry: guided week setup; templates and manual designer remain.
- Stop condition met for acceptance of this checkpoint — no commit/push/deploy performed.
