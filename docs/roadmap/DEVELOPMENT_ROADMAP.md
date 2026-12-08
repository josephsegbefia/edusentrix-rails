# EduSentrix V2 — Development roadmap

**Authority:** `docs/specs/EDUSENTRIX_V2_MASTER_SPEC.md` §14
**Updated:** 2026-12-08 (ED2-00C + hosting direction)
**Rule:** Do not mark later phases complete without evidence. Discovery ≠ implementation.

## Stage status

| ID | Stage | Status | Required outcome |
|---|---|---|---|
| **ED2-00A** | Legacy inventory | **CLOSED** (2026-12-08) | Reproducible snapshot, read-only inventory, initial feature traceability, gaps; owner conditional acceptance including R-26–R-30 enrichment |
| **ED2-00B** | Business-rule extraction | **CLOSED** (2026-12-08) | 120 rules across IAM/FIN/ACA/TIM/COM/COMCL/PLAT/mobile/remaining; catalogues delivered |
| **ED2-00C** | Product/architecture decisions | **COMPLETE — awaiting ED2-00-M** | Solution dependency graph, persona matrix, localization, mobile contracts, migration/testing strategies, decision pack |
| **ED2-00-M** | Discovery acceptance | **Next** | Owner reviews reconciled master, traceability, gaps, approves initial scope & decision pack groups |
| ED2-01A–L | Design Studio | Not started | Brand → interactive studio acceptance |
| ED2-02 | Rails foundation | Not started | Keep scaffold; tenancy, audit, S3 storage, outbox/realtime, queue/tasks, notifications, API skeleton, observability, tests; **Hetzner self-host + Coolify/Docker staging PoC (P-HOST-*); backups/PITR runbooks** |
| ED2-03 | Identity/permissions | Not started | OTP + SMS invitation PoC, memberships, owner, step-up/recovery, isolation tests |
| ED2-04 | Core school workspace | Not started | People, structure, imports, onboarding, country packs |
| ED2-05 | Communications | Not started | Inbound/outbound mail + SMS, routing, inbox |
| ED2-06 | Commercial foundation | Not started | Entitlements, Solutions Centre, billing, trials, usage |
| ED2-07 | Timetable | Not started | Standalone solution pilot gate |
| ED2-08 | Finance | Not started | Collections, ledger reconciliation, payment country gate |
| ED2-09 | Attendance/admissions | Not started | Independently usable solutions |
| ED2-10 | Academics | Not started | Grading, assessments, results, reports, progression |
| ED2-11 | Mobile integration checkpoint | Not started | Konect + Learn contracts E2E (integration starts earlier) |
| ED2-12 | Expansion | Not started | Teaching, advanced exams, workforce, library, commerce |
| ED2-13 | Intelligence | Not started | Leo + defensive monitoring |
| ED2-14 | Migration/rollout | Not started | Rehearsals, security/performance, country launch, cutover, **DR/restore evidence** (planning started ED2-00) |

## ED2-00C exit criteria

- [x] Product & solutions architecture documented
- [x] Personas/permissions architecture documented
- [x] Domain/data + finance/academic/timetable specs
- [x] Localization, identity, communications, commercial specs
- [x] Realtime / tasks / notifications / mobile API architectures
- [x] Design system inventories + Design Studio acceptance plan (no implementation)
- [x] Rails scaffold read-only assessment
- [x] Migration + master acceptance strategies
- [x] Feature disposition for 18 unmapped + removal candidates flagged
- [x] Owner decision pack (grouped)
- [x] Completion report with GO/NO-GO for ED2-00-M
- [x] Hosting architecture (Hetzner self-host, Coolify/Docker evaluation) — docs only, not provisioned
- [ ] Owner review / acceptance (manual gate — **ED2-00-M**)

**ED2-00C documentation complete.** Do **not** begin ED2-01 until ED2-00-M acceptance.

## Design Studio reminder (ED2-01)

Sub-slices A–L per master: brand, tokens, foundations, advanced controls, shells, wizards, loading/motion, toasts/notifications, task centre, persona dashboards, mobile alignment, interactive acceptance. Prototypes do not prove production durability or real-time behaviour.

## Prior checkpoints

ED2-00A and ED2-00B closed under conditional owner acceptance (2026-12-08).
