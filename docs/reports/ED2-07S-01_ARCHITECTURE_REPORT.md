# ED2-07S-01 — Unified Scheduling Architecture Report

**Checkpoint:** ED2-07S-01 Product definition & architecture  
**Date:** 2026-12-11  
**Repo:** `edusentrix-rails` (post ED2-07B+ RESET)  
**Mode:** Design only — **no** implementation, migrations, DB mutation, commit, push, or deploy

### Deliverables

| Document | Path |
|----------|------|
| Product spec | `docs/specs/ED2-07S_UNIFIED_SCHEDULING_SPEC.md` |
| Architecture | `docs/architecture/ED2-07S_UNIFIED_SCHEDULING_ARCHITECTURE.md` |
| UI reuse map | `docs/design/ED2-07S_UI_REUSE_MAP.md` |
| This report | `docs/reports/ED2-07S-01_ARCHITECTURE_REPORT.md` |

---

## 1. Executive summary

EduSentrix needs **one** scheduling foundation for structured, flexible, and mixed school operations. Actual **clock times** are authoritative. Optional Core **named day routines** replace the removed mandatory School Day wizard. Timetable keeps calendars, requirements, and versioning, but **allocations must gain start/end times** and **conflict detection must leave `time_slot_id` grouping**.

Verified in source: allocations require `time_slot_id`; conflicts key on slot IDs; time slots are calendar-wide without weekdays; readiness hard-fails on removed School Day; snapshots default timezone to `Africa/Accra`; weekly capacity multiplies one slot list by day count.

**Recommendation:** Approve Core routine tables + allocation clock-time evolution + interval ConflictDetector + readiness split + snapshot `ed2-07s.1`, then implement as ED2-07S-02 → 03 → 04. Do not restore the deleted School Day feature.

---

## 2. Key findings (source-verified)

| # | Finding | Impact |
|---|---------|--------|
| 1 | `timetable_allocations.time_slot_id` NOT NULL + required association | Blocks flexible lessons |
| 2 | ConflictDetector groups by `[day, time_slot_id, resource]` | Misses cross-slot clock overlaps (Scenario E) |
| 3 | TimeSlots have no weekday/class applicability | Friday/level differences force calendar duplication |
| 4 | Duration not proven equal to end−start | Integrity gap |
| 5 | Capacity = Σ teaching × day count | Wrong for differing daily shapes |
| 6 | `school_day` readiness always missing | Blocks generation path by design until redesigned |
| 7 | Timezone fallback `Africa/Accra` | Not universal — must be explicit |
| 8 | `Ui::TimeAllocationComponent` already exists | Reuse for breakdown bars |
| 9 | Hybrid Ruby + CP-SAT already decided | Do not reopen |

---

## 3. Recommended architecture (compact)

1. **Core:** `scheduling_routines`, `scheduling_routine_intervals`, `scheduling_routine_assignments`, `scheduling_setup_sessions` (draft JSON).
2. **Timetable:** Allocations store authoritative `starts_at_local`/`ends_at_local`; `time_slot_id` optional; TimeSlot retained as optional structured catalog with weekday applicability.
3. **Conflicts:** Half-open interval overlap; version + tenant scoped; transactional locking.
4. **Readiness:** Manual vs generation vs publication tiers; no mandatory removed School Day check.
5. **Snapshots:** New writes `ed2-07s.1`; never mutate history.
6. **UI:** Adaptive one-question experience on existing ViewComponents; Modern Violet; binding UI rule.

---

## 4. Existing implementation impacts

| Area | Change type |
|------|-------------|
| `Timetable::Allocation` | Schema + model evolution |
| `Timetable::ConflictDetector` | Rewrite grouping logic |
| `Timetable::TimeSlot` | Add weekdays / optional routine link; duration consistency |
| `ConfigurationReadiness` / `ConfigurationValidator` | Redesign capacity + remove hard School Day miss; flexible without periods |
| `GenerationInputBuilder` | New schema version; timezone policy |
| Timetable config UI | Continue; teach periods optional for flexible |
| Navigation | Add Core “School week” entry (implementation in 07S-03) |

No restoration of `SchoolDay::*` code or tables.

---

## 5. Proposed schema changes (not applied)

- New Core scheduling tables (routines, intervals, assignments, setup sessions)
- Allocation: add clock columns; backfill; nullify `time_slot_id`
- TimeSlot: weekdays; optional `scheduling_routine_id`; duration check
- Indexes / exclusion strategy for interval conflicts (see architecture)

---

## 6. Decisions required from the owner

Only items that are product/security/irreversible. Engineering defaults otherwise.

### D1 — Core navigation label

| | |
|--|--|
| **Issue** | User-facing name for Core entry |
| **Recommended** | **School week** under Academic setup |
| **Alternative** | “School day” / “Bell schedule” |
| **Consequences** | Affects nav IA and help copy |
| **Blocks implementation?** | Soft — can ship with School week |

### D2 — Weekday numbering continuity

| | |
|--|--|
| **Issue** | Core routines vs Timetable `0..6` (Sun–Sat) |
| **Recommended** | **Keep 0–6** everywhere for Timetable continuity |
| **Alternative** | ISO 1–7 Mon–Sun with conversion layer |
| **Consequences** | Conversion bugs if mixed |
| **Blocks?** | Yes for schema defaults |

### D3 — Confirm lifecycle simplicity

| | |
|--|--|
| **Issue** | Draft → Ready → In use → Replaced → Archived vs heavier approval |
| **Recommended** | **Simple lifecycle** (architecture §8) |
| **Alternative** | Multi-step formal approval boards |
| **Consequences** | Ops overhead vs audit formality |
| **Blocks?** | Soft |

### D4 — Flexible generation granularity (defer detail to 07C)

| | |
|--|--|
| **Issue** | Search increment / performance bounds for flexible solver |
| **Recommended** | **Defer algorithm parameters to ED2-07C** with contract hooks in `ed2-07s.1` |
| **Alternative** | Fix a universal grid now (rejected — owner said no universal 15-min grid) |
| **Blocks 07S-02/03?** | No |

Already decided (do not reopen): unified foundation; actual time authoritative; Core vs Timetable split; free Core routines; Ruby + optional CP-SAT; no restore of removed School Day; Modern Violet UI standard.

---

## 7. Risks

| Risk | Mitigation |
|------|------------|
| UI built before interval conflicts | Gate 07S-03 on 07S-02 integrity services |
| Silently editing published times | Immutability + regenerate messaging (Scenario G) |
| Ambiguous routine assignments | Explicit precedence + block ties |
| Over-modeling (repeat 07B+ complexity) | Cap at proposed four Core tables + Timetable evolution |
| Timezone mistakes | Fail closed when school TZ missing |

---

## 8. Implementation sequencing

1. **ED2-07S-02** — Foundation schema + TimeMath + allocation clock times + ConflictDetector + readiness + snapshot writer  
2. **ED2-07S-03** — Intelligent Core School week UX + routine management + Timetable manual path without required periods  
3. **ED2-07S-04** — Integrated acceptance (functional, visual, security, regression)  

Then owner may authorize **ED2-07C/D**.

---

## 9. Acceptance criteria for this checkpoint (S-01)

- [x] Product boundaries Core vs Timetable documented  
- [x] Structured / flexible / mixed defined without three engines  
- [x] Adaptive question catalogue drafted  
- [x] Source findings on Allocation / ConflictDetector / TimeSlot / readiness / timezone verified  
- [x] TimeSlot retention+evolution recommended  
- [x] Interval conflict design specified  
- [x] Minimal data model + migration strategy (not executed)  
- [x] UI reuse grounded in real components + binding UI rule  
- [x] Owner decisions limited and explicit  
- [x] No implementation / no migrations / no commit  

---

## 10. Remaining limitations

- Algorithmic flexible-solver performance not finalized (07C)
- Exact PostgreSQL EXCLUDE DDL deferred to 07S-02 design detail
- Component timelines not implemented (by design)
- Browser visual work not in scope for S-01
- Owner DB not mutated; no live session inspection required for this checkpoint

---

## 11. Stop

ED2-07S-01 complete for **focused owner architecture approval**.  
Do not start ED2-07S-02 until approved (or explicitly authorized to proceed with listed recommendations).
