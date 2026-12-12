# EduSentrix V2 — Development roadmap

**Authority:** `docs/specs/EDUSENTRIX_V2_MASTER_SPEC.md` §14
**Updated:** 2026-12-12 (ED2-08A Finance foundation authorized. Daily Schedules and Timetable suspended at their recorded checkpoint.)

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

## Staging strategy (owner-revised 2026-12-08 — deferred until after ED2-04)

- **Staging URL:** https://rails.edusentrix.app on **Hetzner + Docker + Coolify + Cloudflare**
- **V1 hard constraint:** tryedusentrix.app domain, database and infrastructure remain untouched
- **ED2-DEP-01A:** preparation complete — **not provisioned**
- **ED2-DEP-01B/C:** **deferred until after ED2-04** (owner authorized ED2-04 progression first)
- **Acceptance:** local ED2-04 gates first; later hosted acceptance on staging
- Detail: `docs/architecture/ED2_STAGING_STRATEGY.md` · `docs/deployment/ED2_STAGING_DEPLOYMENT_GUIDE.md`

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
| **ED2-02A–C** | Platform / tenancy / identity-authz foundation | **CLOSED (local)** | See `ED2-02A-C_CONSOLIDATED_REPORT.md` |
| **ED2-02D–F** | Outbox/realtime, jobs/tasks, audit/notifications/storage | **CLOSED (local)** | See `ED2-02D-F_CONSOLIDATED_REPORT.md` |
| **ED2-02G** | Integrated platform verification and closure | **CLOSED (local)** | See `ED2-02G_PLATFORM_ACCEPTANCE_REPORT.md`; hosted verify = ED2-DEP-01C |
| **ED2-DEV-01** | Development testing infrastructure | **Foundation + ED2-03 persona sessions** | Canonical session persona switch + delivery inspection; no auth bypass |
| **ED2-DEP-01A** | Staging deployment preparation | **COMPLETE** | Guide + report; no provision/deploy. See `ED2-DEP-01A_COMPLETION_REPORT.md` |
| **ED2-DEP-01B** | Coolify / Cloudflare / Hetzner configure | **Deferred until after ED2-04** | Owner chose ED2-04 first |
| **ED2-DEP-01C** | Hosted integration verification | **Deferred until after ED2-04** | After staging exists |
| ED2-02 | Rails foundation | **CLOSED (local)** | Hosted outstanding (DEP-01C) |
| ED2-03 | Auth / registration / onboarding | **FUNCTIONALLY ACCEPTED** | Hosted visual/security checks retained for DEP-01C |
| **ED2-04A–E** | Adaptive shell, owner dashboard, institutional mgmt, team, solutions | **ACCEPTED (with H1 visual)** | See `ED2-04A-E_CONSOLIDATED_REPORT.md` + H1 report |
| **ED2-04-H1** | Authenticated design refinement | **VISUALLY ACCEPTED** | Premium shell/dashboard baseline for subsequent Core pages |
| **ED2-04F** | Shared people records & enrolment | **Superseded visually by H2** | Domain retained; UX corrected in ED2-04-H2 |
| **ED2-04G** | Academic structure & administrator ops | **Superseded visually by H2** | Domain retained; UX corrected in ED2-04-H2 |
| **ED2-04-H2** | V1-informed premium academic + people UX | **IMPLEMENTED — owner review** | Guided/bulk workflows, design-system controls, app illustrations, no-fake-data. See `ED2-04-H2_COMPLETION_REPORT.md` |
| **ED2-04-H3** | Shared domain integrity + solution-aware capability | **IMPLEMENTED — owner review** | ResourceScope, composite FKs, draft security, academic lifecycle, staff linking, capability matrix, import/export gates. See `ED2-04-H3_CONSOLIDATED_REPORT.md` |
| **ED2-04-H3-R** | Final refinement + residual closure | **IMPLEMENTED — consolidated owner review** | Adaptive institutional nav, School Profile tabs, dashboard buckets, H3B-05/staff CSV/Selenium closure. See `ED2-04-H3-R_FINAL_REFINEMENT_REPORT.md` |
| **ED2-04-H4** | Frontend–backend alignment (AUD-01…14) | **ACCEPTED (local development)** | Campus/scopes/DB, academic/people lifecycle, durable CSV, dashboard auth, realtime FE. See `ED2-04-H4_CONSOLIDATED_REPORT.md` + final verification |
| **ED2-04H** | Formal Core closure | **CLOSED (local)** | Owner-authorized after H4 + manual institutional/academic setup. Not production release. See `ED2-04H_FORMAL_CLOSURE_REPORT.md` |
| ED2-04 | Core school workspace | **CLOSED (local)** | Exhaustive manual / hosted / production gates remain tracked as debt |

| ED2-05 | Communications | **ACCEPTED (local)** | Owner accepted for local progression. Evidence: 450/4855, Brakeman 0. Live providers still NO-GO. See `ED2-05B-G_CONSOLIDATED_REPORT.md` |
| ED2-06 | Commercial foundation | **CLOSED (local)** via ED2-06J | Working policies accepted; unpublished prices; live billing NO-GO. See `ED2-06J_FORMAL_COMMERCIAL_CLOSURE_REPORT.md` |
| ED2-07P | Persona workspace foundation | **IMPLEMENTED — owner review** | Owner/admin/teacher/family shells; staff invite states; context switch; fail-closed guardian portal. See `ED2-07P_PERSONA_WORKSPACE_FOUNDATION_REPORT.md` |
| ED2-07A | Timetable foundation | **IMPLEMENTED** | Domain/constraints/readiness/offerings/generation decision. See `ED2-07A_TIMETABLE_FOUNDATION_REPORT.md` |
| ED2-07B | Timetable configuration | **IMPLEMENTED — owner review** | Config UX, readiness, immutable generation input snapshot. No solver. See `ED2-07B_TIMETABLE_CONFIGURATION_REPORT.md` + `ED2-07P-B_CONSOLIDATED_REPORT.md` |
| ED2-07B+ | Intelligent School Day Designer | **REMOVED — ED2-07B+ RESET** | Previous implementation (structures, guided/week designers, planning engine, UI, permissions) deliberately removed by owner decision. Clean slate only — do not treat superseded specs as requirements. See `ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`. |
| ED2-07B+ RESET | Complete School Day feature removal | **CLOSED (local)** | Active School Day code/UI/routes/permissions removed; Timetable disconnected safely; owner OrbStack DB (`55432`) migration `20261211140000` applied; zero `school_day_*` tables/columns. No replacement feature. See `ED2-07B-PLUS-RESET_CLOSURE_REPORT.md`. |
| ED2-07S-PRE | Repository + design-system review export | **COMPLETE** | Archive + manifest for external review. See `docs/exports/ED2-07S-PRE_*`. |
| ED2-07S-01 | Unified scheduling product + architecture | **APPROVED** | Owner approved structured/flexible/mixed one foundation; allocation clock times; interval conflicts. Specs under `docs/specs` / `docs/architecture` / `docs/design`. |
| ED2-07S-02 | Scheduling foundation (schema + integrity) | **IMPLEMENTED** | Core routines/intervals/assignments/sessions; actual-time allocations; interval conflicts; readiness + `ed2-07s.1`. Owner migrate **applied** on `:55432`. See `ED2-07S-02_FOUNDATION_REPORT.md`. |
| ED2-07S-03 | Core School week UX + Timetable integration | **IMPLEMENTED — superseded as primary UX by R1** | Adaptive questionnaire shipped then owner rejected as primary experience. H1/H2 hardening retained. See `ED2-07S-03_SCHOOL_WEEK_REPORT.md`. |
| ED2-07S-R1 | Visual Daily Schedules workspace | **IMPLEMENTED — folded into R2** | Cards, quick create, chronological editor delivered; questionnaire demoted to draft recovery. |
| ED2-07S-R2-H2 | Responsibility separation | **IMPLEMENTED — owner retest** | Structural double/triple periods removed from Core; reserved for Timetable. See `ED2-07S-R2-H2_RESPONSIBILITY_SEPARATION_REPORT.md`. |
| ED2-ACCEL | Accelerated completion programme | **PLAN READY — owner review** | Dec 31 target plan, modules M0–M12, parallel streams, critical path. See `EDUSENTRIX_V2_ACCELERATED_COMPLETION_PLAN.md`. Do not start M1+ until authorized. |
| ED2-07S-04 | Integrated scheduling acceptance | **Not started — deferred** | Use R2 acceptance; then Timetable modules per accelerated plan. |
| ED2-07C | Timetable generation engine | **Not started — blocked** | Plan module **M1**. Requires R2 accept + owner auth. |
| ED2-07D | Timetable review/publish | **Not started** | Plan modules **M2–M3**. |
| ED2-07 | Timetable (overall) | **07P+07A+07B delivered — owner review** | Not commercially available/purchasable. Solver not started. |
| ED2-08A | Finance foundation | Authorized for local implementation and consolidated owner review | See [Finance implementation plan](ED2-08_FINANCE_IMPLEMENTATION_PLAN.md). |
| ED2-NAV-01 | Context-aware solution workspaces | **IMPLEMENTED — owner review** | Shared Core vs solution sidebars + workspace switcher. See `ED2-NAV-01_CONTEXT_AWARE_WORKSPACES_REPORT.md`. |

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

## Daily Schedules and Timetable suspension

The baseline is repository commit `fa00dee` as observed on 2026-12-12. The [ED2-07S-R2-H2 responsibility separation report](../reports/ED2-07S-R2-H2_RESPONSIBILITY_SEPARATION_REPORT.md) records implementation and isolated verification, including 595 Rails runs and 5,576 assertions. It still requires the owner’s actual-draft retest. Retest ordinary periods and interleaved activities, unconfigured/free-time handling and the Core-to-Timetable responsibility boundary. Preserve the owner’s unfinished draft. Earlier selection evidence is historical and does not supersede the later responsibility separation work. The owner draft inspection in that report was read-only. No new owner environment inspection was performed for Finance.

Timetable configuration and generation-input readiness remain at their existing checkpoint. Operational generation work, publication/history acceptance, and the owner decision about reclaiming transition time in Timetable double/triple lessons remain outstanding. Existing dependency release blockers for ViewComponent and image_processing remain open. Scheduling implementation, records and documents are preserved while Finance proceeds.
