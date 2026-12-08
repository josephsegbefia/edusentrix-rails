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
| O-02 | OTP/SMS providers, passkeys/step-up, recovery, child learner identity | ED2-03 | Arkesel + Clerk phone_code observed; not approved V2 stack |
| O-03 | Organisation/campus semantics; full role/permission matrix | ED2-00-M | Proposed in personas/permissions spec; owner approval still required |
| O-04 | First launch countries/languages/curriculum packs; regulatory review | ED2-00C / market | Candidates in master; Ghana pack evidence dense |
| O-05 | Email provider, alias/domain pattern, inbound security, DNS ownership | ED2-05 | Brevo/Resend/Spaceship/IMAP in V1 |
| O-06 | Payment providers, finance invariants, legacy fee policy, accounting scope | ED2-08 | Paystack + GHS assumptions; fee policy extraction required |
| O-07 | Pricing, module limits, trials, grace/read-only, subscription lifecycle | ED2-06 | V1 subscription system exists; prices OPEN |
| O-08 | Konect/Learn repo evidence; mobile reuse; independent Learn consumer offering | ED2-00C / mobile | **Blocker for UI reuse decision:** repos not in workspace |
| O-09 | Exact supporting tokens/fonts/logo; mobile branding; a11y/perf budgets | ED2-01 | Primary violet approved; supporting tokens proposed |
| O-10 | Infrastructure, queue/cable sizing, backup/recovery, telemetry; **Hetzner self-host confirmed as direction**; Coolify vs Kamal, regions, capacity OPEN | ED2-02 / 00-M | See `ED2_HOSTING_AND_DEPLOYMENT_ARCHITECTURE.md`; P-HOST-001–005 |
| O-11 | Scheduling solver; advanced scheduling/exam scope | ED2-07/10 | Timetable conflict checks exist; advanced exams likely P2 |
| O-12 | Migration ownership, pilot/cutover, financial reconciliation, rollback | ED2-00-M/14 | Strategy doc proposed; no dual-write approval; dirty SMS baseline noted |

---

## Proposed changes (not approved)

| Prop ID | Proposal | Raised | Rationale | Approval |
|---|---|---|---|---|
| P-001 | Treat V1 `billing_owner` as migration source toward V2 School Owner **plus** separate billing roles — do not silently rename only | ED2-00A | D-003 gap | **Pending owner** |
| P-002 | Mark V1 `OTPChallenge` and legacy `Invite` model as remove-candidates after dependency confirmation | ED2-00A | Unused/deprecated paths | **Pending owner** |
| P-003 | Classify meetings, polls, fundraising as P2 defer unless owner prioritizes | ED2-00A | Master §2 “classify in ED2-00” | **Pending owner** |
| P-004 | Rebuild mobile API contracts from live `/api/parent`, `/api/konect`, `/api/learn/mobile` code; retire stale checklist as evidence | ED2-00A | Doc drift | **Pending owner** |
| P-005 | Use git SHA `f87810e8` + note dirty SMS branch as discovery baseline; freeze a clean tag before ED2-00B rule extraction if possible | ED2-00A | Reproducibility | **Pending owner** |
| P-ACA-001 | Canonical academics = assessment-engine; legacy gradebook migration/read only | ED2-00B | Dual-path evidence BR-ACA-0004 | **Pending owner** |
| P-COMCL-001 | Add Timetable/Attendance/Library/Commerce feature keys; production enforcement fail-closed | ED2-00B | BR-COMCL-0002/0003 | **Pending owner** |
| P-RT-001 | Replace SSE/polling with outbox + Action Cable / mobile invalidation | ED2-00B | BR-PLAT-0004; D-010 | **Pending owner** |
| P-IAM-001 | International E.164 phone-first identity replacing Ghana-only normalization | ED2-00B | BR-IAM-0008; D-002/D-004 | **Pending owner** |
| P-SCAFFOLD-001 | Keep existing Rails 8.1.4.1 scaffold; do not regenerate; close ED2-02 gaps incrementally | ED2-00C | Scaffold assessment | **Pending owner** (recommended) |

---

## Ledger change log

| Date | Entry |
|---|---|
| 2026-12-08 | Seeded D-001–D-010 and O-01–O-12 from master; added P-001–P-005 from ED2-00A inventory. No architecture decision closed beyond documenting evidence. |
| 2026-12-08 | ED2-00C product/architecture pack delivered; owner decision pack grouped; no OPEN item silently closed; scaffold versions recorded under O-01 as observed-not-approved. |
| 2026-12-08 | Hetzner self-host + Coolify/Docker evaluation direction added; P-HOST-001–005 recorded; no servers provisioned. |

---

## Checkpoint closures

| Date | Checkpoint | Decision | Notes |
|---|---|---|---|
| 2026-12-08 | ED2-00A | **CLOSED** | Conditional owner acceptance including late domain enrichment (R-26–R-30). Mandatory closure checks passed: deliverables present, 92 unique feature IDs, evidence paths verified, D-001–D-010 preserved, V1 porcelain unchanged vs inventory baseline. V2 workspace contains a Rails scaffold created outside ED2-00A discovery (observed 2026-12-08 ~11:55); not attributed to 00A agent work. ED2-00B authorized. |
| 2026-12-08 | ED2-00B | **CLOSED** | Conditional owner acceptance; mandatory closure checks passed (120 unique rules, domain docs, 92 features, 18 unmapped tracked, V1 unchanged, no failed-agent evidence). |
| 2026-12-08 | ED2-00C | **COMPLETE — awaiting ED2-00-M** | Architecture/specs delivered; proposals not auto-approved; Design Studio not started. |
| 2026-12-08 | ED2-00B business-rule extraction complete (120 rules); proposals P-ACA-001, P-COMCL-001, P-RT-001, P-IAM-001 recorded. |
| 2026-12-08 | ED2-00B CLOSED under conditional acceptance; ED2-00C started. |
