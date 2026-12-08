# EduSentrix V2 — Development roadmap

**Authority:** `docs/specs/EDUSENTRIX_V2_MASTER_SPEC.md` §14
**Updated:** 2026-12-08 (ED2-03 auth/onboarding complete — awaiting acceptance; ED2-02 technical closure recommended)
**Rule:** Do not mark later phases complete without evidence. Discovery ≠ implementation.

## Development strategy (owner-authorized 2026-12-08)

From ED2-WEB-01 onward EduSentrix V2 proceeds as **feature-driven application development**:

- Build real product surfaces and public pages first.
- Improve reusable `Ui::*` components when defects appear in real workflows.
- Add components when required by application needs.
- Keep Design Studio as a living catalogue (not a gate that blocks features).
- Preserve architecture, security, accessibility and regression standards.
- Avoid unnecessary isolated component acceptance cycles.

**ED2-01A** remains CLOSED. **ED2-01B** remains implemented but not fully accepted — selection positioning/trigger defects (M1 / M1-H1) stay open until owner retest; fix at the reusable layer when those controls are needed. Do not silently close 01B.

## Staging strategy (owner-revised 2026-12-08 — deferred until after ED2-03)

- **Proposed staging (unchanged):** https://rails.edusentrix.app on **Hetzner + Docker + Coolify + Cloudflare**
- **V1 hard constraint:** tryedusentrix.app domain, database and infrastructure remain untouched
- **Sequence revision:** staging infrastructure and deployment preparations (**ED2-DEP-01A/B**, Hetzner, Coolify, Cloudflare) occur **after ED2-03 authentication and onboarding**
- **Hosted integration verification:** tracked as **ED2-DEP-01C** (not claimed during ED2-02)
- **Acceptance:** ED2-02/03 local gates first; later owner acceptance primarily on hosted staging
- **Dev Lab:** keep foundation, seeds and deterministic scenarios; elaborate dashboards remain deferred
- Detail: `docs/architecture/ED2_STAGING_STRATEGY.md`

## Stage status

| ID | Stage | Status | Required outcome |
|---|---|---|---|
| **ED2-00A** | Legacy inventory | **CLOSED** (2026-12-08) | Reproducible snapshot, read-only inventory, initial feature traceability, gaps; owner conditional acceptance including R-26–R-30 enrichment |
| **ED2-00B** | Business-rule extraction | **CLOSED** (2026-12-08) | 120 rules across IAM/FIN/ACA/TIM/COM/COMCL/PLAT/mobile/remaining; catalogues delivered |
| **ED2-00C** | Product/architecture decisions | **CLOSED** (2026-12-08) | Accepted via ED2-00-M |
| **ED2-00-M** | Discovery acceptance | **CLOSED** (2026-12-08) | Groups A–H approved; see acceptance report |
| **ED2-01A** | Design System Foundation | **CLOSED** (2026-12-08) | Owner 74/74 (M1–M7 + M3-H1); M8 technical closure; accepted light + Violet Midnight dark baseline |
| **ED2-01B** | Advanced Design Studio controls | **COMPLETE — awaiting acceptance** | Select/date/overlays/tables/specialized/uploaders; M1 ON HOLD / M1-H1 corrective work delivered — owner retest pending; see `ED2-01B_COMPLETION_REPORT.md` + `ED2-01B-M1-H1_COMPLETION_REPORT.md` |
| **ED2-WEB-01** | Public marketing website | **CLOSED** (2026-12-08) | Owner accepted H2; final report `ED2-WEB-01_FINAL_ACCEPTANCE_REPORT.md` |
| **ED2-WEB-02** | Dedicated solution marketing pages | **CLOSED** (2026-12-08) | Owner accepted 10/10; see `ED2-WEB-02_FINAL_ACCEPTANCE_REPORT.md` |
| **ED2-WEB-03** | Product, institutional & brand pages | **CLOSED** (2026-12-08) | Owner accepted 10/10; see `ED2-WEB-03_FINAL_ACCEPTANCE_REPORT.md` |
| **Marketing phase** | Public marketing website | **CLOSED** (2026-12-08) | WEB-01–03 accepted; preserve marketing surfaces |
| **ED2-01C**–L | Design Studio continued | **Deferred / as-needed** | No longer a hard blocker for feature work; Studio remains catalogue |
| **ED2-02A–C** | Platform / tenancy / identity-authz foundation | **Technically complete — owner closure recommended** | See `ED2-02A-C_CONSOLIDATED_REPORT.md` |
| **ED2-02D–F** | Outbox/realtime, jobs/tasks, audit/notifications/storage | **Technically complete — owner closure recommended** | See `ED2-02D-F_CONSOLIDATED_REPORT.md` |
| **ED2-02G** | Integrated platform verification and closure | **Technically complete — owner closure recommended** | See `ED2-02G_PLATFORM_ACCEPTANCE_REPORT.md`; hosted verify = ED2-DEP-01C |
| **ED2-DEV-01** | Development testing infrastructure | **Foundation + ED2-03 persona sessions** | Canonical session persona switch + delivery inspection; no auth bypass |
| **ED2-DEP-01A/B** | Staging infra + Coolify/Cloudflare prep | **Deferred until after ED2-03 acceptance** | No Hetzner/Coolify/Cloudflare work in this checkpoint |
| **ED2-DEP-01C** | Hosted integration verification | **Deferred** | Track after staging exists; not claimed locally |
| ED2-02 | Rails foundation | **Technically complete — owner closure recommended** | Local gates verified; hosted outstanding |
| ED2-03 | Auth / registration / onboarding | **COMPLETE — awaiting acceptance** | See `ED2-03_CONSOLIDATED_COMPLETION_REPORT.md` |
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

**Discovery CLOSED.** **ED2-01A CLOSED** (M8). **ED2-01B COMPLETE — awaiting owner acceptance** (M1 defects remain open). **Marketing phase CLOSED** (WEB-01–03). **ED2-02A–C authorized.** Authenticated school onboarding remains ED2-03+.

Accepted UI baseline for all subsequent EduSentrix web work: Modern Violet `#6D28D9`, accepted light theme, refined Violet Midnight dark theme, canonical tokens, `Ui::*` ViewComponents, Design Studio reference at `/design-studio` (non-production by default). See `docs/reports/ED2-01A-M8_FINAL_ACCEPTANCE_REPORT.md`.

## Design Studio reminder (ED2-01)

Sub-slices A–L per master: brand, tokens, foundations (**01A done**), advanced controls (**01B implemented — acceptance pending**), shells, wizards (**01C**), loading/motion, toasts/notifications (**01D**), task centre, persona dashboards, mobile alignment, interactive acceptance. Prototypes do not prove production durability or real-time behaviour.

## Prior checkpoints

ED2-00A and ED2-00B closed under conditional owner acceptance (2026-12-08).
