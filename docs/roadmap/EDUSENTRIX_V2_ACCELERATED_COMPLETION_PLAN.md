# EduSentrix V2 — Accelerated Completion Plan

**Date:** 2026-12-12  
**Owner target:** complete application ready before January 2027 (aim **31 Dec 2026**)  
**Authority:** `EDUSENTRIX_V2_MASTER_SPEC.md` · `DEVELOPMENT_ROADMAP.md` · decision ledger  
**Method:** fewer micro-checkpoints · end-to-end modules · browser-verified delivery · UI standard binding  

**Honesty rule:** This plan does **not** invent completion percentages or guarantee full production readiness by 31 Dec. It distinguishes *implemented*, *locally accepted*, *live-verified*, and *production-ready*.

---

## 0. Current checkpoint closure (ED2-07S-R2-H2)

| Item | Status |
|---|---|
| Remove Core double-period combine/split UI + write paths | **Done** |
| Reserve extended lessons for Timetable (docs + boundaries) | **Done** |
| Preserve owner draft `430bfb95-610f-46da-b68b-3671b0de630f` | **Verified unchanged** |
| Unallocated interval + refined timeline (no redesign) | **Done** |
| Questionnaire combine option removed / coerced | **Done** |
| Automated gates | **595 / 5576 green** (last H2 suite); Brakeman 0 |
| Evidence | `docs/reports/ED2-07S-R2-H2_RESPONSIBILITY_SEPARATION_REPORT.md` |

**Stop for owner R2 retest of Daily Schedules.** Do not start ED2-07C until owner accepts R2 and authorizes the next module.

---

## 1. Verified implementation status (12 Dec 2026)

### Acceptance vocabulary

| Label | Meaning |
|---|---|
| Implemented | Code present with checkpoint evidence |
| Locally accepted | Owner authorized local progression |
| Live-verified | Hosted/staging evidence |
| Production-ready | Customer live ops authorized |

### Master matrix

| Area | Status | Acceptance | Remaining effort | Parallel? |
|---|---|---|---|---|
| Free Core (auth, tenancy, people, academics structure, shell) | Strong local | Locally accepted · not hosted · not prod | **M** soak/debt | Yes |
| Communications engine (ED2-05) | Implemented | Local · live SMS/email **NO-GO** | **S–M** activation | Yes (non-live) |
| Commercial / SaaS billing (ED2-06) | Scaffold closed | Local · live payments **NO-GO** · prices unpublished | **S–L** if activated | Yes (non-live) |
| Persona workspaces (ED2-07P) | Implemented | Owner review | **S–M** | Yes |
| Timetable foundation/config (07A/B) | Implemented | Owner review · not purchasable | **S** polish | Limited |
| Daily Schedules (07S) | Implemented | **R2 owner retest** | **S** close | Gate |
| Timetable generation (07C) | Missing | Blocked on R2 + auth | **L–XL** | After R2 |
| Timetable editor/publish (07D) | Missing | Not started | **L** | After 07C start |
| School Finance (ED2-08) | Missing | **Blocked until owner authorizes** | **XL** | Only if unblocked |
| Attendance / Admissions (ED2-09) | Missing | — | **L–XL** | Later |
| Academics assessment (ED2-10) | Structure only | Assessment missing | **XL** | Later |
| Teaching / expansion (ED2-12) | Thin teacher Core | — | **XL** | Defer |
| Intelligence (ED2-13) | Stub | — | **XL** | Defer |
| Mobile Konect + Learn (ED2-11) | `/api/v1/ping` only | Repos / contracts missing | **L–XL** | If repos supplied |
| Marketing website (WEB) | Complete | Owner accepted | **S** sync | Yes |
| Staging / DEP (01B/C) | Prep only (01A done) | Not provisioned | **M–L** | **Yes — high leverage** |
| Design system | 01A closed · 01B M1 open | Feature-driven thereafter | **S–M** | Yes |
| Production / DR (ED2-14) | Planning only | No restore evidence | **L–XL** | After staging |

**Nothing in the repo is production-ready today.** Local closures ≠ live-verified ≠ production-ready.

---

## 2. Complete remaining scope (approved product)

Do **not** silently drop approved scope. Items below remain in the product vision; Dec sequencing chooses *order*, not deletion.

### Must remain in product (owner trade-off only if explicit)

1. Free Core operational school (people, structure, permissions, Daily Schedules)
2. Timetable as standalone purchasable solution (config → generate → edit → publish)
3. School Finance (fees, collections, reconciliation) — separate from SaaS billing
4. Communications with real delivery when authorized
5. Attendance, Admissions, Academics assessment as independent solutions
6. Konect + Learn API contracts and role journeys
7. Entitlement-enforced marketplace / subscriptions
8. Hosted staging proof, then production path with backups/DR evidence

### Stretch vs achievable by 31 Dec (honest)

| Achievable if focused (stretch) | Not credible in same 19 days without major sacrifice |
|---|---|
| Daily Schedules R2 accepted | Full production launch |
| Timetable 07C **started** with working generation slice | Finance MVP + Timetable publish + live billing + mobile E2E |
| Staging provisioned + smoke (DEP-01B/C) | Full ED2-09…13 |
| Live SMS on staging (if owner authorizes) | Country cutover / V1 migration |
| Entitlement hardening for Timetable pilot | Advisory-free production release without upgrade work |

---

## 3. Consolidated implementation checkpoints (modules)

Replace micro H-slices with **end-to-end modules**. Each module ends only when browser journeys pass and ordinary defects are fixed.

| ID | Module | Outcome | Depends on |
|---|---|---|---|
| **M0** | Daily Schedules R2 close | Owner accepts 07S-R2; Timetable boundary locked | Owner retest |
| **M1** | Timetable Generation A | Ruby generation for structured days: place singles/doubles, respect protections/transitions, hard conflicts, readiness true path, no false “complete” claims | M0 + owner auth 07C |
| **M2** | Timetable Manual Editor | Create/move/split extended lessons per class; undo; conflict UX; does not mutate Core routines | M1 foundation |
| **M3** | Timetable Publish Pilot | Version publish when hard-clear; class/teacher views; entitlement gate; catalogue still gated until commercial auth | M2 |
| **M4** | Staging DEP-01B/C | `rails.edusentrix.app` provisioned; `/up` `/ready`; hosted smoke of auth + Core | Owner infra |
| **M5** | Live delivery gate (optional) | Arkesel SMS and/or school email on staging only | M4 + owner auth |
| **M6** | Commercial activation (optional) | Publish price books / recorded→live Paystack — **explicit auth** | M4 + owner auth |
| **M7** | School Finance foundation | Chart/fee plans/invoices/payments (school ledger) — **only if owner prioritizes over Timetable depth** | Owner auth 08 |
| **M8** | Attendance MVP | Mark + reports for class day | Core |
| **M9** | Admissions MVP | Application → enrolment handoff | Core (+ Finance optional) |
| **M10** | Academics assessment MVP | Schemes, assessments, results entry | Core structure |
| **M11** | Mobile contracts freeze | OpenAPI for Konect/Learn priority journeys | Domain APIs + O-08 repos |
| **M12** | Production readiness | Advisories, backups/restore evidence, performance, DR drill | M4+ |

---

## 4. Dependency graph (critical path)

```
M0 Daily Schedules accept
        │
        ├──────────────► M1 Timetable Generation
        │                      │
        │                      ▼
        │                 M2 Manual Editor
        │                      │
        │                      ▼
        │                 M3 Publish Pilot
        │
M4 Staging ──► M5 Live SMS/email (opt) ──► deeper hosted soak
        │
        └──────────────► M6 Live commercial (opt)

M7 Finance  (only if owner re-prioritizes; can fork after M0)
M8–M10      after Core stable; parallel once Timetable or Finance chosen
M11         after domain APIs exist for those solutions
M12         after M4 + chosen product modules
```

**Critical path to a usable Timetable product:** `M0 → M1 → M2 → M3`  
**Critical path to hosted proof:** `M4 → (M5)`  
**Highest parallel leverage:** run **M4** beside Timetable modules.

---

## 5. Parallel workstreams (isolated worktrees / DBs)

| Stream | Owns | Isolation rule |
|---|---|---|
| **A — Scheduling** | `app/services/scheduling`, `app/services/timetable`, school_week UI, related tests | Own branch/worktree; no DEP/env secrets |
| **B — Platform/DEP** | Docker/Coolify docs, staging env, CI smoke | No owner DB; no V1 |
| **C — Commercial/Comms activation** | Feature flags, provider adapters (still default off) | Never enable live without owner switch |
| **D — Next solution spike** | Finance **or** Attendance skeleton (owner choice) | Separate schema migration ownership; integrate at agreed windows |
| **E — Design-system debt** | ED2-01B M1 select defects when blocking | Fix in `Ui::*` only |

**Shared-file ownership (merge discipline):**

- Migrations: single writer per day; rebase before merge  
- `Navigation::Registry`, `Entitlements::Gate`, design tokens: Stream lead + short lock  
- `edusentrix-workspace.css`: Scheduling UI owns timeline; others avoid drive-by restyles  
- Owner DB `:55432`: **read-only** except authorized migrations

---

## 6. Proposed daily milestones (12–31 Dec 2026)

Calendar assumes **owner R2 accept by 13 Dec** and **07C authorized**. Slip R2 → shift Timetable right; keep M4 moving.

| Date | Focus | Exit criteria |
|---|---|---|
| **12 Dec** | H2 complete + this plan | Plan ready for owner review *(today)* |
| **13 Dec** | Owner R2 retest; authorize next module | M0 closed or defect list |
| **14–15 Dec** | M1 scaffold: generation service, contract `ed2-07s.1` consumers, structured placement of singles/doubles | Failing→passing generation tests; no UI claim of “complete” without results |
| **16–17 Dec** | M1 hard conflicts + protections + transition span rules | Browser: generate draft allocations for one school fixture |
| **18–19 Dec** | M2 editor: place/move/split extended lesson | Browser journey green; Core routines unchanged |
| **20–21 Dec** | M3 publish path + views | Publish blocked on hard conflicts; success path versioned |
| **14–21 Dec (parallel)** | M4 staging provision + smoke | Hosted login + Core page load |
| **22–23 Dec** | Integration harden + entitlement “Timetable usable under entitlement” | Catalogue still not public unless M6 |
| **24–26 Dec** | Buffer / defect burn-down / optional M5 SMS | Soak list closed or tracked |
| **27–28 Dec** | Owner Timetable pilot acceptance | Written GO/NO-GO for pilot |
| **29–30 Dec** | Release-gate pack: Brakeman, audits, advisory plan, backup drill doc | Gate report |
| **31 Dec** | Freeze + status snapshot | Honest “what is live-ready vs not” board |

**If owner prioritizes Finance over Timetable depth:** swap 14–21 Dec to M7 foundation; Timetable stays at config-only until January.

---

## 7. Release gates (every module + Dec freeze)

Mandatory before claiming a module done:

1. Focused + relevant domain tests green  
2. Full Rails suite green (or known flake documented with isolated pass)  
3. Brakeman 0 new warnings  
4. Zeitwerk + design-token check  
5. Tailwind build  
6. **Automated browser journey** for the module’s primary workflow  
7. Visual self-review vs EduSentrix UI standard (no redesign)  
8. Tenancy / authorization / entitlement checks  
9. No owner-DB pollution; isolated test DB for synthetics  
10. Security advisories: disposition updated (ViewComponent major; image_processing)

**Production release additional (not claimed for 31 Dec unless owner forces):**

- DEP-01C hosted verify  
- Live SMS/email authorized and monitored  
- Price publish + live payments authorized **or** explicitly offline  
- Backup + restore evidence  
- Performance budget for critical pages  
- Advisory upgrades or accepted risk waiver

---

## 8. Methodology change (binding going forward)

1. Prefer **module prompts** (M1–M3 style) over many H-slices.  
2. Reuse `Scheduling::*`, `Timetable::*`, `Commercial::*`, `Ui::*`, Dispatch — no second engines.  
3. Deliver end-to-end workflows; fix ordinary broken controls before owner acceptance.  
4. Consolidate minor visual polish inside the same module.  
5. Stop only at module boundaries or owner gates.  
6. Preserve critical quality/security gates (section 7).  
7. No new design system; follow `.cursor/rules/edusentrix-ui-standard.mdc`.

---

## 9. Risks and blockers

| Risk | Impact | Mitigation |
|---|---|---|
| R2 acceptance delayed | Blocks M1 | Keep M4 parallel; burn Core debt |
| 07C CP-SAT / solver complexity | Misses Dec publish | Phase A Ruby-only generation; CP-SAT optional later |
| Owner wants Finance + Timetable both deep | Overload | Explicit trade-off (section 10) |
| Live provider auth delayed | No live-verify | Staging with recorded adapters still proves hosting |
| Shared migration collisions in parallel streams | Breaks CI | Single migration owner per day |
| Advisory upgrades (VC 4.x) | Regress UI | Spike early on branch; don’t block M1 |
| Scope pressure → silent cuts | Trust loss | Trade-offs only via owner approval list |

---

## 10. Decisions requiring owner approval

Approve/reject before unauthorized work starts:

1. **Accept ED2-07S-R2** Daily Schedules (or defect list).  
2. **Primary Dec path:** Timetable M1–M3 **vs** Finance M7 **vs** Staging-first M4.  
3. Authorize **ED2-07C** (and whether CP-SAT is in Dec scope or post-Dec).  
4. Authorize **ED2-08 Finance** start date (or confirm deferred to January).  
5. Authorize **DEP-01B** staging provision now (recommended parallel).  
6. Authorize **live SMS** (Arkesel) on staging (optional).  
7. Authorize **price publication / live Paystack** (default: remain NO-GO through Dec).  
8. Confirm **no silent scope deletion** — deferrals must be named stretch/backlog, not “done”.  
9. Mobile: supply **Konect/Learn repos** (O-08) or accept Dec mobile = contracts-only/docs.  
10. Production claim by 31 Dec: **not recommended**; accept “pilot-ready Timetable + staged hosting” as Dec target unless overridden.

---

## 11. Recommended Dec 31 target (proposed)

**Default recommendation (subject to owner approval):**

- Daily Schedules accepted (M0)  
- Timetable Generation + Editor + Publish pilot locally complete (M1–M3) — **pilot, not commercial launch**  
- Staging provisioned and smoked (M4)  
- Live payments / public Timetable purchase / Finance / mobile E2E / Intelligence → **January backlog** with dates  

This maximizes a coherent school scheduling product while creating the hosted path required for real acceptance — without pretending the entire V2 catalogue is production-ready.

---

## 12. Stop condition

- ED2-07S-R2-H2 corrections: **complete — awaiting owner retest**  
- Accelerated plan: **this document**  
- **Do not** begin M1/M4/M7 until owner reviews this plan and authorizes the next module  

Evidence: `docs/acceptance/ED2-07S-R2-H2/` · Report: `docs/reports/ED2-07S-R2-H2_RESPONSIBILITY_SEPARATION_REPORT.md`
