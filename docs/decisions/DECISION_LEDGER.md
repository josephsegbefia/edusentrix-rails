# EduSentrix V2 — Decision ledger

**Purpose:** Record approved directions, open decisions, and proposed changes. Agents must not silently resolve OPEN items.
**Seeded:** ED2-00A (2026-12-08) from `EDUSENTRIX_V2_MASTER_SPEC.md`
**Change rule:** Append entries; do not rewrite history. Link evidence and checkpoint IDs.

---

## Approved owner directions (D-001–D-010)

| ID | Statement | Status | Source | Notes from ED2-00A |
|---|---|---|---|---|
| D-001 | Rebuild on Ruby on Rails with independently adoptable school solutions; preserve valuable V1 functionality and improve usability | **Approved** | Master §0 | V1 Next/Mongo inventoried; Rails 8.1.4.1 scaffold present (read-only assessed in 00C); business domains not implemented |
| D-002 | Build for Africa, not Ghana alone; internationalize identity, structure, curricula, language, finance, integrations | **Approved** | Master §0 | V1 Ghana-centric evidence logged (R-05); country packs pending |
| D-003 | Distinct experiences for school owner, administrator, bursar, teacher, parent; preserve student and platform operator roles | **Approved** | Master §0 | **Gap:** no `school_owner` in V1; `billing_owner` closest |
| D-004 | Invite by SMS, not email; passwordless phone OTP sign-in | **Approved** | Master §0 | V1 SMS path partial/flagged; email invites still primary legacy path |
| D-005 | Mature bidirectional school email (parents ↔ schools threaded via EduSentrix) | **Approved** | Master §0 | Strong V1 email engine; provider/DNS OPEN |
| D-006 | Konect and EduSentrix Learn connect to Rails backend; plan both from outset | **Approved** | Master §0 | API contracts in V1; mobile repos not supplied |
| D-007 | Modern Violet visual identity; premium, playful yet serious UX | **Approved** | Master §0 | V1 already uses `#6d28d9`; Design Studio still required |
| D-008 | Own reusable design system; custom dropdowns/date pickers; stepped wizards | **Approved** | Master §0 | Fragments in V1; unify in ED2-01 |
| D-009 | Beautiful loading; durable long-job progress; mature toast system | **Approved** | Master §0 | BackgroundJob + Task Centre + Sonner evidence |
| D-010 | Authorized data changes appear without manual refresh | **Approved** | Master §0 | V1 partial SSE/polling — not sufficient |

---

## Open decisions (O-01–O-12)

| ID | Decision pending | Gate | ED2-00A discovery note |
|---|---|---|---|
| O-01 | V2 repository location/name; Rails/Ruby/PostgreSQL version pins | ED2-00-M/02 | Path `edusentrix-rails` confirmed. Scaffold observed Ruby **4.0.10** / Rails **8.1.4.1** / PostgreSQL via `pg` — **official pin approval still OPEN** |
| O-02 | OTP/SMS providers, passkeys/step-up, recovery, child learner identity | ED2-03 PoC done — decisions still OPEN | **PoC complete 2026-12-08** (first-party OTP + sessions). Still OPEN: production SMS provider, email sign-in, recovery beyond verified-phone OTP, step-up factor for contact/privileged/financial changes, child Learn identity. Contact-change recovery remains disabled. |
| O-03 | Organisation/campus semantics; full role/permission matrix | ED2-03/04 | **Approved 2026-12-08** hierarchy + permission architecture direction; record-level auth required |
| O-04 | First launch countries/languages/curriculum packs; regulatory review | ED2-00C / market | Candidates in master; Ghana pack evidence dense |
| O-05 | Email provider, alias/domain pattern, inbound security, DNS ownership | ED2-05 | Brevo/Resend/Spaceship/IMAP in V1 |
| O-06 | Payment providers, finance invariants, legacy fee policy, accounting scope | ED2-08 | Paystack + GHS assumptions; fee policy extraction required |
| O-07 | Pricing, module limits, trials, grace/read-only, subscription lifecycle | ED2-06 | **Lifecycle direction approved 2026-12-08**; prices/trials/grace still OPEN |
| O-08 | Konect/Learn repo evidence; mobile reuse; independent Learn consumer offering | Mobile gate | Repos still missing; **independent learner architecture approved (Group G)** — not consumer launch |
| O-09 | Exact supporting tokens/fonts/logo; mobile branding; a11y/perf budgets | ED2-01 | Primary violet approved; owner logo adopted (illustrated mark + favicon); remaining supporting tokens/mobile branding/budgets still open |
| O-10 | Remaining infra sizing/telemetry after Group F hosting approvals | ED2-02 | P-HOST-001–005 approved with PoC/validation conditions; no provisioning yet |
| O-11 | Scheduling solver; advanced scheduling/exam scope | ED2-07/10 | Timetable conflict checks exist; advanced exams likely P2 |
| O-12 | Migration ownership, pilot/cutover, financial reconciliation, rollback | ED2-00-M/14 | Strategy doc proposed; no dual-write approval; dirty SMS baseline noted |

---

## Proposed changes (not approved)

| Prop ID | Proposal | Raised | Rationale | Approval |
|---|---|---|---|---|
| P-001 | Treat V1 `billing_owner` as migration source toward V2 School Owner **plus** separate billing roles — do not silently rename only | ED2-00A | D-003 gap | **Approved 2026-12-08** (SoD preserved) |
| P-002 | Mark V1 `OTPChallenge` and legacy `Invite` model as remove-candidates after dependency confirmation | ED2-00A | Unused/deprecated paths | **Approved 2026-12-08** — replace subject to dep verification; do not migrate as V2 auth |
| P-003 | Classify meetings, polls, fundraising as P2 defer unless owner prioritizes | ED2-00A | Master §2 “classify in ED2-00” | **Approved 2026-12-08** — deferred from P0/P1 |
| P-004 | Rebuild mobile API contracts from live `/api/parent`, `/api/konect`, `/api/learn/mobile` code; retire stale checklist as evidence | ED2-00A | Doc drift | **Pending owner** |
| P-005 | Use git SHA `f87810e8` + note dirty SMS branch as discovery baseline; freeze a clean tag before ED2-00B rule extraction if possible | ED2-00A | Reproducibility | **Pending owner** |
| P-ACA-001 | Canonical academics = assessment-engine; legacy gradebook migration/read only | ED2-00B | Dual-path evidence BR-ACA-0004 | **Approved 2026-12-08** — golden tests & history gates |
| P-COMCL-001 | Add Timetable/Attendance/Library/Commerce feature keys; production enforcement fail-closed | ED2-00B | BR-COMCL-0002/0003 | **Approved 2026-12-08** |
| P-RT-001 | Replace SSE/polling with outbox + Action Cable / mobile invalidation | ED2-00B | BR-PLAT-0004; D-010 | **Approved 2026-12-08** |
| P-IAM-001 | International E.164 phone-first identity replacing Ghana-only normalization | ED2-00B | BR-IAM-0008; D-002/D-004 | **Approved 2026-12-08** |
| P-SCAFFOLD-001 | Keep existing Rails 8.1.4.1 scaffold; do not regenerate; close ED2-02 gaps incrementally | ED2-00C | Scaffold assessment | **Approved 2026-12-08** (implicit via 00-M / ED2-01 start) |
| P-HOST-001 | Prefer Coolify+Docker on Hetzner as primary deploy path; evaluate vs scaffold Kamal; pick one production path | ED2-00C | Owner Hetzner direction | **Approved 2026-12-08** — staging PoC required; Kamal alternate until validated |
| P-HOST-002 | Select Hetzner region(s) for pilot vs production (capacity/location OPEN) | ED2-00C | Hosting architecture | **Approved 2026-12-08** — single-region pilot subject to latency/country/data assessment |
| P-HOST-003 | Dedicated PostgreSQL with PITR + encrypted off-server WAL vs Coolify-embedded DB for production | ED2-00C | ENG-01 backups | **Approved 2026-12-08** |
| P-HOST-004 | S3-compatible object storage product for Active Storage | ED2-00C | Scaffold local disk gap | **Approved 2026-12-08** — Hetzner-native preferred if suitable |
| P-HOST-005 | Adopt proposed pilot/commercial/large-scale RPO/RTO classes as working targets | ED2-00C | Hosting §8 | **Approved 2026-12-08** as measurable targets; validate before customer SLAs |
| P-LEARN-001 | Architectural support for independent learners without mandatory school membership | ED2-00-M | Group G | **Approved 2026-12-08** — architecture only; not consumer launch |
| P-DEV-001 | Shift from isolated Design Studio gating to feature-driven application development; Studio remains living catalogue; fix reusable defects in real workflows | ED2-WEB-01 | Owner authorization | **Approved 2026-12-08** — ED2-01A stays CLOSED; ED2-01B acceptance remains OPEN |

---
## Approved architecture directions (ED2-00-M)

Rename note: rows above marked **Approved** retain original proposal wording; implementation gates remain as recorded in `ED2-00-M_ARCHITECTURE_ACCEPTANCE_REPORT.md`.

---

## Ledger change log

| Date | Entry |
|---|---|
| 2026-12-08 | Seeded D-001–D-010 and O-01–O-12 from master; added P-001–P-005 from ED2-00A inventory. No architecture decision closed beyond documenting evidence. |
| 2026-12-08 | ED2-00C product/architecture pack delivered; owner decision pack grouped; no OPEN item silently closed; scaffold versions recorded under O-01 as observed-not-approved. |
| 2026-12-08 | Hetzner self-host + Coolify/Docker evaluation direction added; P-HOST-001–005 recorded; no servers provisioned. |
| 2026-12-08 | ED2-00-M owner approved Groups A–H with conditions; discovery CLOSED; ED2-01A authorized. |
| 2026-12-08 | ED2-01A owner accepted M1–M7 + M3-H1 (74/74); M8 technical closure executed; ED2-01A CLOSED; ED2-01B READY FOR AUTHORIZATION. Accepted UI baseline recorded (Modern Violet `#6D28D9`, light theme, Violet Midnight dark). O-09 final logo remains open. |
| 2026-12-08 | ED2-01B authorized and implemented (advanced interactive components). Status: COMPLETE — awaiting owner manual acceptance. ED2-01C not started. See `docs/reports/ED2-01B_COMPLETION_REPORT.md`. |
| 2026-12-08 | **P-DEV-001** Owner authorized shift from isolated Design Studio gating to **feature-driven application development**. Design Studio remains a living catalogue. ED2-01A stays CLOSED. ED2-01B acceptance (incl. M1 selection defects / M1-H1 correction) remains OPEN — do not silently close. **ED2-WEB-01** marketing website authorized and implemented. |
| 2026-12-08 | **P-MKT-001** Marketing creative direction: colored editorial line-art illustrations; light-mode-only for public/customer-facing surfaces (dark tokens/engine preserved, deferred). ED2-WEB-01-H1 refinement authorized. |

---

## Checkpoint closures

| Date | Checkpoint | Decision | Notes |
|---|---|---|---|
| 2026-12-08 | ED2-00A | **CLOSED** | Conditional owner acceptance including late domain enrichment (R-26–R-30). Mandatory closure checks passed: deliverables present, 92 unique feature IDs, evidence paths verified, D-001–D-010 preserved, V1 porcelain unchanged vs inventory baseline. V2 workspace contains a Rails scaffold created outside ED2-00A discovery (observed 2026-12-08 ~11:55); not attributed to 00A agent work. ED2-00B authorized. |
| 2026-12-08 | ED2-00B | **CLOSED** | Conditional owner acceptance; mandatory closure checks passed (120 unique rules, domain docs, 92 features, 18 unmapped tracked, V1 unchanged, no failed-agent evidence). |
| 2026-12-08 | ED2-00C | **CLOSED** (accepted via 00-M) | Architecture/specs delivered. |
| 2026-12-08 | ED2-00-M | **CLOSED** | Owner approved Groups A–H; discovery phase closed; ED2-01A authorized. See `ED2-00-M_ARCHITECTURE_ACCEPTANCE_REPORT.md`. |
| 2026-12-08 | ED2-01A | **CLOSED** | Owner 74/74 manual checks (M1–M7 + M3-H1). M3 held for dark visual quality; M3-H1 refined Violet Midnight dark then PASS. M8 technical closure: tokens/drift OK, 20 tests/51 assertions green, favicon provisional E-mark, Studio prod-gated, final screenshots under `docs/acceptance/ED2-01A/final/`. See `ED2-01A-M8_FINAL_ACCEPTANCE_REPORT.md`. ED2-02+ not started. |
| 2026-12-08 | ED2-01B | **COMPLETE — awaiting acceptance** | Advanced interactive components (`es/` overlay stack, selects, date/time, overlays, data table, phone/currency/OTP, uploader). Studio sections + fixtures. 50 tests / 147 assertions. Browser artifacts under `docs/acceptance/ED2-01B/`. Console severe=0 after overlay lifecycle fix. **M1 ON HOLD**; M1-H1 corrective report delivered. See `ED2-01B_COMPLETION_REPORT.md`. |
| 2026-12-08 | Strategy | **P-DEV-001 approved (owner)** | Feature-driven development; Studio as catalogue; fix reusable defects in context of real features. |
| 2026-12-08 | ED2-WEB-01 | **COMPLETE — awaiting acceptance** | Premium public marketing website + lead capture. See `ED2-WEB-01_COMPLETION_REPORT.md`. |
| 2026-12-08 | ED2-WEB-01-H1 | **COMPLETE — awaiting acceptance** | Illustrated editorial creative refinement; light-mode-only public surfaces (P-MKT-001); seven-section homepage; enquiry confirmation integrity. See `ED2-WEB-01-H1_COMPLETION_REPORT.md`. |
| 2026-12-08 | ED2-WEB-01-H2 | **Accepted** | Visual polish + illustrated FAQ; owner mandate to preserve all illustrations. See `ED2-WEB-01-H2_COMPLETION_REPORT.md`. |
| 2026-12-08 | ED2-WEB-01 | **CLOSED** | Owner accepted H2 (8/8 homepage checks). Baseline locked. See `ED2-WEB-01_FINAL_ACCEPTANCE_REPORT.md`. |
| 2026-12-08 | ED2-WEB-02 | **CLOSED** | Owner accepted 10/10. See `ED2-WEB-02_FINAL_ACCEPTANCE_REPORT.md`. |
| 2026-12-08 | ED2-WEB-03 | **CLOSED** | Owner accepted 10/10 final marketing checks. See `ED2-WEB-03_FINAL_ACCEPTANCE_REPORT.md`. |
| 2026-12-08 | Marketing phase | **CLOSED** | WEB-01–03 accepted; preserve marketing website. |
| 2026-12-08 | ED2-02 / ED2-02A–C | **AUTHORIZED** | Platform configuration, institutional tenancy, identity & authorization foundation. Do not begin ED2-02D until 02A–C accepted. |
| 2026-12-08 | ED2-02A–C | **COMPLETE — awaiting acceptance** | UUID institutional hierarchy, Current tenancy context, identity/memberships/RBAC/entitlement fail-closed boundary, `/api/v1` ping, `/ready`. See `ED2-02A-C_CONSOLIDATED_REPORT.md`. ED2-02D not started. |
| 2026-12-08 | ED2-DEV-01 | **Foundation delivered** | `/dev-lab` (opt-in `DEV_LAB_ENABLED`), demo institutions/personas/tasks; no auth bypass. See `ED2_DEV_LAB_SPEC.md`. |
| 2026-12-08 | ED2-02A–C security review | **GO** | VC 3.27.0: GHSA-8qw7 is 4.x patch line; 3.27 has 3.x backport / CVE-2026-54497 unaffected `<4`. Design Studio/Dev Lab allowlisted partials; Brakeman warnings 0. Dev Lab local-only. Demo restore hardened. See `ED2-02A-C_SECURITY_REVIEW.md`. |
| 2026-12-08 | ED2-02D–F | **COMPLETE — awaiting acceptance** | Outbox+Cable, Solid Queue/tasks, audit, notifications, authorized storage, Dev Lab diagnostics. See `ED2-02D-F_CONSOLIDATED_REPORT.md`. **GO for ED2-02G.** ED2-03 not started. |
| 2026-12-08 | Staging strategy | **Proposed — deferred until after ED2-03** | Staging host remains `rails.edusentrix.app`; V1 untouched. **ED2-DEP-01A/B** (Hetzner/Coolify/Cloudflare) and **ED2-DEP-01C** hosted verification deferred until after authentication/onboarding. See `ED2_STAGING_STRATEGY.md`. |
| 2026-12-08 | ED2-02D–F deploy readiness | **Hardened (no deploy)** | Container web/worker/release roles, SSL/Cable/host env, solid-on-primary option, readiness for Coolify, external dispatch off by default, Dev Lab/Design Studio denied on staging/production. |
| 2026-12-08 | ED2-02G | **COMPLETE — awaiting acceptance** | Integrated local verification of ED2-02A–F; Select geometry test fixed; Brakeman 0; VC advisory disposition unchanged. **Recommend ED2-02 closure + GO ED2-03.** Hosted checks tracked as ED2-DEP-01C. See `ED2-02G_PLATFORM_ACCEPTANCE_REPORT.md`. |
| 2026-12-08 | ED2-02 | **Technically complete — owner closure recommended** | 02A–G locally verified (159→194 suite growth includes ED2-03). Hosted verification remains ED2-DEP-01C. Do not begin DEP-01 until ED2-03 accepted. |
| 2026-12-08 | ED2-03 | **FUNCTIONALLY ACCEPTED** | Owner authorized progression after manual auth/onboarding/invitation/context tests. H1 corrections complete. Visual/security hosted checks retained for DEP-01C. External SMS off. Recovery/step-up fail-closed pending O-02. See `ED2-03_CONSOLIDATED_COMPLETION_REPORT.md` + H1 reports. |
| 2026-12-08 | ED2-02 | **Local closure recommended** | 02A–G locally verified; hosted verification remains ED2-DEP-01C. |
| 2026-12-08 | ED2-DEP-01A | **COMPLETE** | Staging prep for `rails.edusentrix.app`. No provision/DNS/deploy. See `ED2_STAGING_DEPLOYMENT_GUIDE.md` + `ED2-DEP-01A_COMPLETION_REPORT.md`. |
| 2026-12-08 | O-02 SMS provider | **Arkesel prepared (not activated)** | Adapter + env catalogue ready subject to owner approval; default staging uses `recorded` adapter; `EDUSENTRIX_EXTERNAL_DISPATCH=false`. |
| 2026-12-08 | ED2-02 | **CLOSED (local)** | Owner recorded local platform closure; hosted integration/security gates preserved for ED2-DEP-01C. |
| 2026-12-08 | ED2-03 | **FUNCTIONALLY ACCEPTED (confirmed)** | Manual auth/onboarding/invitation/context tests accepted; visual/security hosted checks retained. |
| 2026-12-08 | ED2-DEP-01B/C | **Deferred until after ED2-04** | Owner authorized ED2-04 progression instead of external deployment. |
| 2026-12-08 | ED2-04A–E | **AUTHORIZED** | Adaptive School Owner workspace, institutional management, team/permissions, solution marketplace + entitlement integration. Coordinated checkpoint; do not begin 04F–G until accepted. |
| 2026-12-08 | ED2-04A–E | **IMPLEMENTED — owner review** | Shell, dashboard, institutional mgmt, team/permissions, solutions marketplace delivered. See `ED2-04A-E_CONSOLIDATED_REPORT.md`. **Do not begin ED2-04F–G** until accepted. |
| 2026-12-08 | ED2-04-H1 | **VISUALLY ACCEPTED** | Owner accepted improved authenticated workspace visual direction from H1 screenshots. See `ED2-04-H1_AUTHENTICATED_DESIGN_REFINEMENT_REPORT.md`. |
| 2026-12-08 | ED2-04A–E / H1 gates | **PASSED for progression** | 04A–E: 235/1081/0 failures (2 Selenium env skips). H1 focused workspace/UI green; Brakeman 0; design tokens OK. Staging still deferred. |
| 2026-12-08 | ED2-04F–G | **AUTHORIZED** | Coordinated checkpoint: shared institutional records, academic structure, people/enrolment, School Administrator dashboard. Canonical roadmap ED2-04 remaining Core people/structure. Do not begin ED2-05+ / Timetable / Finance. |
| 2026-12-08 | ED2-04-H1 | **VISUAL ACCEPTANCE RECORDED** | Owner accepted H1 authenticated workspace screenshots as baseline for subsequent Core pages before F–G. |
| 2026-12-08 | ED2-04F–G | **IMPLEMENTED — owner review** | Shared institutional records, academic setup, people/enrolment, School Admin/Owner dashboards. Suite 241/1118 green (2 Selenium env skips). Brakeman 0. Screenshots `docs/acceptance/ED2-04F-G/`. See `ED2-04F-G_CONSOLIDATED_REPORT.md`. **Stop before ED2-05 / 04H work.** |
| 2026-12-08 | ED2-04F–G visual quality | **REJECTED (owner)** | Academic setup and people-management UX judged basic CRUD; H1 shell/dashboard remain accepted visual foundation. |
| 2026-12-08 | ED2-04-H2 | **AUTHORIZED** | V1-informed premium corrective for academic setup + people management; guided/bulk workflows; app-exclusive illustrations; strict no-fake-data. Do not begin ED2-04H until H2 reviewed. |
| 2026-12-08 | ED2-04-H2 | **IMPLEMENTED — owner review** | Guided year/levels/classes/subjects + people UX; SharedRecordsSeeder disconnected from Demo::Seeder; suite 245/1176 green; Brakeman 0; VC advisory disposition unchanged. See `ED2-04-H2_COMPLETION_REPORT.md` + `ED2-04-H2_V1_WORKFLOW_COMPARISON.md`. **Stop before ED2-04H.** |
| 2026-12-08 | No-fake-data (dev DB) | **Policy enforced** | Do not auto-populate fabricated institutional ops records into owner-managed development DB; inventory prior seed only; cleanup requires owner approval. |
| 2026-12-08 | ViewComponent advisory | **TRACKED** | bundler-audit GHSA-8qw7-6phv-7q6p on 3.27.0; upgrade path `>= 4.14.0` deferred (major). Resolve before production. |
| 2026-12-08 | Finance accounts (ED2-08) | **Requirement recorded** | Country-aware institutional financial accounts (bank, MoMo, cash/petty cash, settlement, statement import, reconciliation). No passwords/PINs; provider capabilities vary by country. Spec: `ED2_FINANCIAL_ENGINE_SPEC.md` §8. Not implemented in ED2-04. |
| 2026-12-08 | Shared institutional records | **Boundary documented** | Solutions share Core people/structure; Timetable/Finance/Attendance minimum deps recorded. Full People UX = ED2-04F. See `ED2_SHARED_INSTITUTIONAL_RECORDS.md`. |
| 2026-12-08 | P-RT-001 | **Implemented (foundation)** | Transactional outbox + Action Cable with server-side subscription auth; at-least-once + idempotent receipts. Production auth plug-in waits for ED2-03. |
| 2026-12-08 | P-RT-001 / Cable auth | **Session-backed** | `Cable::Authenticator` resolves `edusentrix_session`; suspended memberships lose institutional Cable identity. |
| 2026-12-08 | O-09 logo | **Owner mark adopted (partial O-09)** | Owner-provided e + mortarboard logo restyled to illustration language; wired into marketing/Design Studio brand marks and `public/favicon.ico` / `icon.png` / `icon.svg`. Remaining O-09 supporting tokens/mobile branding/a11y-perf budgets still open. |
| 2026-12-08 | ED2-00B business-rule extraction complete (120 rules); proposals P-ACA-001, P-COMCL-001, P-RT-001, P-IAM-001 recorded. |
| 2026-12-08 | ED2-00B CLOSED under conditional acceptance; ED2-00C started. |
| 2026-12-09 | ED2-04-H3 | **IMPLEMENTED — owner review** | Shared domain integrity, resource scoping, draft security, academic lifecycle, staff invite linking, capability matrix, import/export permissions. Owner UI preserved. Do **not** begin ED2-04H. See `ED2-04-H3_CONSOLIDATED_REPORT.md`. |
| 2026-12-09 | Academic year “current” | **Retained as `status: active`** | Separate current flag not introduced; activation via `AcademicYearLifecycle` only. |
| 2026-12-09 | Student promotion policy | **OPEN / unavailable** | Boundary documented; no guessed promotion rules in H3. |
| 2026-12-09 | Curriculum ≠ country | **Documented + UI aligned (H3-R)** | Education packs remain country references (GH/NG only); unsupported countries get explicit manual-config note; international curricula not claimed. |
| 2026-12-09 | Organisation governance_mode | **Approved (H3-R)** | Persist `independent_school` \| `educational_organisation`; never infer solely from school count. Adaptive nav via `Institutions::Experience`. |
| 2026-12-09 | ED2-04-H3-R | **IMPLEMENTED — consolidated owner review** | Adaptive institutional UX, School Profile tabs, dashboard buckets, residual closures. See `ED2-04-H3-R_FINAL_REFINEMENT_REPORT.md`. **Stop before ED2-04H.** |
| 2026-12-10 | ED2-04-H4 | **IMPLEMENTED — owner acceptance** | AUD-01…14 alignment: Gate applicable_scopes, ResourceScope wiring, durable CSV ImportReview, student lifecycle managers, guardian async search, dashboard auth-before-render, realtime FE sync, ActiveStorage UUID fix. Suite 407/4251 green. See `ED2-04-H4_CONSOLIDATED_REPORT.md`. **Stop before ED2-05 / ED2-04H.** |
| 2026-12-10 | CSV import confirmation | **All-or-nothing default** | Durable `ImportReview`; confirm only when invalid_rows == 0; no silent partial import. |
| 2026-12-10 | Active Storage record_id | **String for UUID models** | Migration `20261210150000_fix_active_storage_record_id_for_uuid`; orphaned bigint attachments deleted. |
| 2026-12-10 | ED2-04-H4 final closure | **GO for owner acceptance** | Bound session drafts; dual-browser realtime evidence; attachment security verified. Legacy Oakwood governance remains owner decision. See `ED2-04-H4_FINAL_CLOSURE_VERIFICATION.md`. **Stop before ED2-04H / ED2-05.** |
| 2026-12-10 | Oakwood Education Trust governance | **OPEN — owner decision** | `independent_school` with 2 schools (Empty Demo School). Access currently school-scoped only (safe). No silent elevation. |
| 2026-12-10 | ED2-04-H4 / ED2-04H | **ACCEPTED for continued local development** | Owner reviewed H4 + manually configured academic structure; authorized roadmap progression. Scope is **not** exhaustive manual acceptance of every feature and **not** production release authorization. Evidence: 420/4332 green, Brakeman 0, dual-browser realtime, draft + Active Storage UUID corrections. See `ED2-04H_FORMAL_CLOSURE_REPORT.md`. |
| 2026-12-10 | ED2-04H formal Core closure | **CLOSED (local)** | H3/H3-R/H4 evidence reused. Academic offerings 312/156 reviewed — no integrity defect; UI clarity refinements tracked. Critical blockers: none for local ED2-05. |
| 2026-12-10 | ED2-05 Communications foundation | **AUTHORIZED (local)** | Shared Dispatch + categories + ledger fields. Live SMS/email/push still require explicit authorization. Commercial packaging remains ED2-06. See `ED2-05_COMMUNICATIONS_FOUNDATION_REPORT.md`. |
| 2026-12-10 | Academic offering UX refinements | **TRACKED (pre-Timetable/Academics)** | Curriculum-aware recommendations, verified mappings, clearer level/class semantics, deduped headlines, bulk modify, concise directory. Do not auto-alter owner assignments. |
| 2026-12-10 | Core technical debt register | **TRACKED** | Oakwood governance; Empty Demo School; 3 orphan Active Storage blobs; student promotion; ViewComponent GHSA; child identity; step-up auth; account recovery; ownership restructuring; production PG backup/DR. Do not delete/modify legacy data without authorization. |
| 2026-12-11 | ED2-05B–G communications engine | **IMPLEMENTED — owner review (local)** | Shared engine complete for Core + future solutions. Suite 450/4855 green; Brakeman 0. Live SMS/email/push/WhatsApp **NO-GO** without authorization. ED2-06 blocked. See `ED2-05B-G_CONSOLIDATED_REPORT.md`. |
| 2026-12-11 | Future Connect differentiation | **RECORDED (not implemented)** | Intelligent audiences; announcements; institutional inbox; parent acknowledgements; digital consent/permission slips; surveys; scheduled campaigns; no-code automation; official WhatsApp Business; analytics; Leo-assisted messaging with human review; Konect integration. |
| 2026-12-11 | Communications webhooks | **DISABLED by default** | Arkesel callback route rejects until `EDUSENTRIX_COMMS_WEBHOOKS=true` and provider-documented verification configured. |
| 2026-12-11 | ED2-05 local acceptance | **ACCEPTED for local progression** | Owner authorized ED2-06. Evidence reused: 450 runs / 4855 assertions / Brakeman 0 / ED2-05 screenshots. Live external delivery and manual auth soak **not** newly claimed. |
| 2026-12-11 | ED2-06 commercial foundation | **IMPLEMENTED — owner review (local)** | SaaS billing domain delivered. Ghana prices/bundles draft-only. Live Paystack/payments NO-GO. Platform publish fail-closed (step-up OPEN). See `ED2-06_COMMERCIAL_POLICY_DECISIONS.md` + `ED2-06_CONSOLIDATED_REPORT.md`. **Stop before ED2-07.** |
| 2026-12-11 | O-07 pricing/trials/grace | **WORKING policies accepted; activation OPEN** | Ghana prices/bundles/30-day trial/14-day grace accepted as working policy — **unpublished / not live-activated**. See commercial policy register. |
| 2026-12-11 | ED2-06J formal commercial closure | **CLOSED (local) — GO for ED2-07A** | Suite 477/4995; Brakeman 0; checkout journey evidence. Live payments/publication NO-GO. See `ED2-06J_FORMAL_COMMERCIAL_CLOSURE_REPORT.md`. |
| 2026-12-11 | ED2-07A Timetable foundation | **IMPLEMENTED — owner review (local)** | Domain/constraints/readiness/offerings resolver/generation decision delivered. Catalogue remains planned. Stop before full engine/workspace. See `ED2-07A_TIMETABLE_FOUNDATION_REPORT.md`. |
| 2026-12-11 | Timetable generation approach | **WORKING recommendation** | Hybrid: Ruby constraint layer + heuristic/backtracking Phase A; optional CP-SAT only with owner approval if needed. No external solver installed in 07A. |

---

## ED2-07B+ RESET — Complete School Day feature removal (2026-12-11)

| Field | Value |
|---|---|
| Decision | Remove the previous School Day implementation entirely (structures, guided/week designers, planning engine, UI, permissions, schema) without implementing a replacement |
| Status | **Approved by owner** — removal checkpoint in progress / pending owner DB migrate authorization |
| Product intentions retained historically | Simple one-question setup, selectable answers, named routines, week-aware setup, automatic period calculation, multiple custom activities/breaks/meals, double periods, real-time guidance, plain English, current UI standards — **not** authorization to rebuild now |
| Timetable | Preserve ED2-07A/B foundation; disconnect School Day consumers; keep generation unavailable; hybrid Ruby + optional CP-SAT decision unchanged |
| Schema | Forward migration `20261211140000_ed2_07bp_reset_drop_school_day.rb` only; historical create migrations retained |
| Evidence | `docs/reports/ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`, `docs/acceptance/ED2-07B-PLUS-RESET/` |
| Supersedes | ED2-07B+ / R1 / R2 / R2-C implementation instructions and active School Day contracts |

---

## ED2-07S-02 — Unified scheduling foundation (2026-12-11)

| Field | Value |
|---|---|
| Decision | Implement approved ED2-07S-01 unified scheduling backend foundation (structured/flexible/mixed; actual-time allocations; Core routines; interval conflicts; `ed2-07s.1`) |
| Status | **IMPLEMENTED — foundation review**; owner development DB migrate **not** applied |
| Free Core | `scheduling.week.manage` / `read` / `confirm` — no Timetable entitlement |
| School Day | Remains removed; not restored |
| Next | ED2-07S-03 School week UI after foundation review — no solver (07C) yet |
| Evidence | `docs/reports/ED2-07S-02_FOUNDATION_REPORT.md`, `docs/acceptance/ED2-07S-02/` |

---

## ED2-07S-03 — Intelligent School week UI (2026-12-11)

| Field | Value |
|---|---|
| Decision | Ship complete Core School week UX on ED2-07S-02 foundation (adaptive Q&A, live preview, confirmation, management) |
| Status | **IMPLEMENTED — primary UX superseded by ED2-07S-R1** |
| Navigation | Customer label **School week**; free Core `scheduling.week.*` |
| Out of scope | Timetable solver (07C), editor (07D), School Day restore |
| Evidence | `docs/reports/ED2-07S-03_SCHOOL_WEEK_REPORT.md`, `docs/acceptance/ED2-07S-03/` |

---

## ED2-07S-R1 — Visual Daily Schedules workspace (2026-12-11)

| Field | Value |
|---|---|
| Decision | Replace mandatory adaptive questionnaire as primary School week UX with visual Daily Schedules (cards, quick create, chronological editor) |
| Status | **IN PROGRESS — stop for R2 acceptance** |
| Backend | Retain ED2-07S-02 domain; H1/H2 validation integrity; questionnaire drafts convertible, never auto-activated |
| Deferred | Drag/resize; same-day structured+flexible hybrid in one routine; 07C/07D |
| Evidence | `docs/reports/ED2-07S-R1_DAILY_SCHEDULES_REPORT.md`, `docs/acceptance/ED2-07S-R1/` |

---

## ED2-07S-R2-H2 — Daily Schedules / Timetable responsibility separation (2026-12-12)

| Field | Value |
|---|---|
| Decision | Structural double/triple/combined teaching periods are a **Timetable** responsibility. Daily Schedules defines ordinary teaching opportunities and protected activities only. |
| Status | **IMPLEMENTED — owner retest** |
| Supersedes | Prior ED2-07S-R2-H2 period-selection integrity prompt (combine/multi-select in Core) |
| Core removed | Combine/split UI, selection checkboxes, combine/split routes, `combined_units` write acceptance |
| Retained | `DoublePeriodService` adjacency math for future Timetable; `merged_block` column for historical/future contract; transitions; unallocated intervals; `period_overrides` document field |
| Evidence | `docs/reports/ED2-07S-R2-H2_RESPONSIBILITY_SEPARATION_REPORT.md`, `docs/acceptance/ED2-07S-R2-H2/` |

