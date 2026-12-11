# ED2-00A — Risk and gap register

**Snapshot:** `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`
**Legend:** Severity `S0` blocker · `S1` high · `S2` medium · `S3` low
**Note:** Security items are **hypotheses requiring verification**, not confirmed exploits.

| ID | Area | Finding | Severity | Evidence | Validation plan |
|---|---|---|---|---|---|
| R-01 | Identity | V2 requires passwordless phone OTP; V1 primary auth is Clerk; `OTPChallenge` is unused email password OTP | S1 → **mitigated in V2 PoC** | V2: first-party OTP + sessions (ED2-03) | Remaining O-02: production SMS provider, recovery, step-up, child identity; do not treat V1 OTPChallenge as solution |
| R-02 | Identity | SMS invitations Ghana-only normalization; dispatch disabled by default | S1 | `channel.ts:25-40,60-62`; `phone/ghana.ts` | International E.164 design; flag-safe PoC; no live SMS until approved |
| R-03 | Persona | No School Owner role; `billing_owner` is narrower payment persona | S1 | `roles.ts:6-14`; billing-owner sidebar | Explicit owner permission matrix in ED2-00C (O-03) |
| R-04 | Tenancy | No Organisation/campus hierarchy model | S1 | No Organisation model; `School.ts` root | Decide TEN-01 semantics before Rails schema |
| R-05 | Localization | Widespread Ghana defaults (GHS `*100`, Basic/SHS, regions, Arkesel, bank sort codes, default TZ `Africa/Accra`, NaCCA) | S0 for pan-African claim | `money.ts`; `School.ts:24`; School TZ default; 401 Ghana-related hits | Country packs; currency exponents; LOC gates — no unverified pan-African claim |
| R-06 | Finance | Money helpers assume 2-decimal /100 | S1 | `lib/fees/money.ts:9-19` | Currency exponent audit in ED2-00B/08 |
| R-07 | Finance | Historic payout/platform fee obligations must not change silently | S1 | Disbursement/payout models; master FIN-02 | Extract fee policy before migration (O-06) |
| R-08 | Email | Inbound routing attaches by `routingToken`; unrouted/platform fallback paths need tenant consistency review | S1 (hypothesis) | `attach-unrouted-inbound.ts:24-45`; `process-inbound-email.ts` | Call-graph + tenant tests in ED2-00B/05; quarantine mismatches |
| R-09 | Email | Multiple providers (Brevo, Resend, Spaceship, IMAP) increase operational complexity | S2 | `lib/email/providers/*`; webhooks | Provider selection O-05 |
| R-10 | Mobile | Konect & Learn **app repos missing**; only APIs/docs in V1 tree | S1 | No mobile repos at supplied paths; O-08 | Obtain repos before rewrite-vs-adapt decision |
| R-11 | Mobile | `MOBILE_API_CONTRACT_CHECKLIST.md` stale vs implemented `/api/parent` | S2 | Checklist vs `src/app/api/parent` | Rebuild contract from code + OpenAPI in ED2-00C/11 |
| R-12 | Mobile | Parent docs describe email invite + password; V2 forbids email invites for school personas | S1 | `PARENT_MOBILE_API_CONTRACT.md` auth section | Align mobile onboarding to SMS/OTP |
| R-13 | Real-time | No universal committed-event sync; SSE partial + polling | S1 → **mitigated in V2 foundation** | V1: `useFeesSSE.ts`; V2: transactional outbox + Cable (ED2-02D); local verify ED2-02G | Hosted Cable soak = ED2-DEP-01C after ED2-03; production sessions required |
| R-14 | UX | Custom controls exist but inconsistent (Radix select vs premium; direct sonner imports; Ghana phone widget) | S2 | `components/ui/*`; toast usage | Design Studio ED2-01 |
| R-15 | Entitlements | `FEATURE_KEYS` omit clear timetable/library/attendance/store keys while UI exists | S1 | `feature-keys.ts:16-78` vs admin pages | Inventory all gates; fail-closed unknown keys |
| R-16 | RBAC | `bursar`/`staff`/`parent`/`student` empty baseline permissions in rbac; subroles ignored for auth | S1 | `rbac.ts` (~197-274 per inventory) | Full permission matrix O-03 |
| R-17 | Migration | Mongo→Postgres identity: email-required users vs phone-first V2; dirty V1 tree on SMS branch | S0 | `User.ts` email required; branch `feat/sms-arkesel-s1` dirty | Crosswalk design; freeze revision for migration baseline |
| R-18 | Migration | Dual deprecated `User.role/schoolId` and memberships | S1 | `User.ts:17-24` | Single SoT cutover plan |
| R-19 | Security | Learn mobile auth separate username/password; child data exposure rules need explicit design | S1 | Learn auth routes; MOB-03 | Guardian consent + scoping tests |
| R-20 | Security | Platform assisted access / bootstrap OTP must stay audited and distinct | S2 | Platform models/routes | ED2-03 operator auth design |
| R-21 | Product | Meetings, polls, fundraising, demo, proposals unclassified vs solution table | S2 | Feature rows V1-F-1601–1605 | Owner disposition in ED2-00-M |
| R-22 | WhatsApp | Transport stub only | S3 | notifications/whatsapp stub | Optional expansion; not P0 |
| R-23 | Evidence | No tests executed in 00A; cannot claim PASS on behaviour | S1 | Kickoff rules | ED2-00B extracts rules; later gates run tests in isolated env |
| R-24 | Commercial | Pricing/trials/usage metering OPEN | S2 | O-07 | ED2-06 infrastructure delivered 2026-12-11; prices/trials still unpublished/unactivated |
| R-25 | Infra | Deployment, queue sizing, backup targets OPEN — now scoped to Hetzner self-host + Coolify/Docker evaluation | S2 | O-10; ED2_HOSTING_AND_DEPLOYMENT_ARCHITECTURE.md | Validate Coolify vs Kamal; PITR/restore drills in ED2-02 |
| R-26 | Timetable | School-wide “master timetable” API/docs exist; primary planner UX is class-embedded — no dedicated admin master page found | S2 | `api/admin/timetable/master`; `ClassScheduleTab`; `MASTER_TIMETABLE_REBOOT_SPEC.md` | Confirm UX gap in ED2-00B; TIM-01 school-wide publish path |
| R-27 | Tasks UX | `/admin/tasks` is deferred-tasks markdown docs, not the durable Task Centre; real centre is `background-tasks` / platform background-work | S2 | Domain inventory of `admin/tasks` vs `BackgroundTaskCenter` | Avoid conflating in V2 nav; TASK-02 naming |
| R-28 | Academics | Dual paths: assessment-engine vs legacy `Assessment` / compatibility shims | S2 | `lib/academics` legacy helpers; root assessment specs + tests | Consolidate in ED2-00B rule extraction; no silent dual ledgers |
| R-29 | Quality | Admissions and commerce/store have thin automated test footprints relative to API/UI depth | S2 | Admissions/store domain inventory; few dedicated suites | Add regression cases in ED2-00B/09 |
| R-30 | Real-time evidence | Architecture skim missed SSE; product still not full RT-01 (SSE slices + polling + LiveKit meetings) | S2 | `useFeesSSE.ts`; `sse-manager.ts`; LiveKit meetings | Treat SSE as partial precedent only |
| R-31 | Commercial | Subscription enforcement flag defaults open (`SUBSCRIPTION_ENFORCEMENT_ENABLED!==true`) | S1 | `resolve-school-entitlements.ts:14-22` | V2 `Entitlements::Gate` fail-closed; ED2-06 sync in place |
| R-32 | Finance | Refund/reversal first-class symmetry not confirmed | S1 | BR-FIN-0016 | Extract adjustments vs refunds before migration |
| R-33 | IAM | Dev teacher login route present | S2 | `api/auth/dev-teacher-login` | Ensure absent/disabled in V2 prod |
| R-34 | Academics | Dual path proposal P-ACA-001 pending owner approval | S2 | BR-ACA-0004 | Decide in ED2-00C/00-M |

## Gaps mapped to D-001–D-010

| Decision | Gap vs V1 | Trace |
|---|---|---|
| D-001 Rails modular rebuild | V1 is Next/Mongo; valuable domains mapped in CSV | inventory + matrix |
| D-002 Africa-first | Ghana-centric defaults pervasive | R-05 |
| D-003 Personas incl. School Owner | Owner missing as first-class role | R-03 |
| D-004 SMS invite + phone OTP | Partial SMS; Clerk-centric auth | R-01, R-02 |
| D-005 Bidirectional email | Strong V1 base; security/tenant review needed | R-08, R-09 |
| D-006 Konect + Learn | APIs present; app repos missing | R-10 |
| D-007 Modern Violet | Already `#6d28d9`; polish via Design Studio | V1-F-1609 |
| D-008 Design system / wizards | Fragments exist; not unified | R-14, V1-F-1505/1507 |
| D-009 Loading / toasts / Task Centre | BackgroundJob + Task Centre + Sonner exist; maturity uneven | V1-F-1501–1503 |
| D-010 Real-time without refresh | Partial SSE/polling only | R-13 |

| R-35 | Architecture | Scaffold present but Action Mailbox/ViewComponent/OTP/OpenAPI gaps | S2 | ED2_RAILS_SCAFFOLD_ASSESSMENT.md | Close in ED2-02/03/05 |
| R-36 | Product | 18 former unmapped features dispositioned pending owner | S2 | ED2-00C_FEATURE_DISPOSITION_REGISTER.csv | Accept/adjust at ED2-00-M |
| R-37 | Process | Proposals still pending; risk of silent approval creep | S1 | ED2-00C_OWNER_DECISION_PACK.md | Owner signs Groups A–D before ED2-01 |

| R-38 | Infra | Coolify vs Kamal dual-path risk if both used without ownership | S2 | Scaffold `.kamal`; hosting proposal P-HOST-001 | Single production deploy path after PoC |
| R-39 | Infra | WebSocket/Cable behind reverse proxy on self-hosted edge | S1 | Action Cable + Solid Cable; hosting §2/§5 | Staging soak tests before pilot |
| R-40 | Compliance | Country data-residency vs single Hetzner region assumption | S1 | Localization + hosting §12; O-04 | Region/cell design per market evidence — no unverified readiness claim |
| R-41 | Continuity | Backups without tested restore = false confidence | S1 | Hosting §8; ENG-01 | Mandatory restore drills before commercial launch |
| R-42 | Process | ED2-00-M approved; implementation gates must not be treated as done | S2 | ED2-00-M report | Track PoC gates in ED2-02/03/05/06/08 |
| R-43 | Marketing | Risk of fabricating social proof / availability on public site | S1 | ED2-WEB-01 spec | Truthful copy; Planned-for-V2 labels; no fake testimonials |
| R-44 | Design | ED2-01B M1 selection positioning defects remain open | S2 | M1-H1 report | Fix reusable select when needed; owner retest |
| R-45 | Marketing | Limited photography set (2 AI assets); school-leader is small (379×152) | S3 | `app/assets/images/marketing/` | Do not stretch; request additional assets later |

## ED2-00C updates

- Architecture specs propose resolutions for O-03/O-12/R-08 handling without closing OPEN items.
- Mobile contracts remain provisional (R-10).
- Refund gap R-32 unchanged.
- Hetzner self-host + Coolify/Docker direction documented; P-HOST-001–005 pending; no provisioning performed.

## ED2-04F–G updates (2026-12-08)

| ID | Area | Finding | Severity | Notes |
|---|---|---|---|---|
| R-46 | Dependencies | ViewComponent 3.27.0 advisory GHSA-8qw7-6phv-7q6p (slot/with_content state leak) | S2 | Upgrade to `>= 4.14.0` before production; deferred mid-checkpoint (major) |
| R-47 | Identity | Child independent learner identity + privileged step-up remain fail-closed | S1 | Intentionally not weakened for student registration |
| R-48 | Privacy | Shared people records increase child PII surface | S1 | Mitigated by school scoping, audit, minimized outbox payloads; continue export/attachment reviews in later slices |
| R-49 | AuthZ | Campus membership could receive sibling-campus rows via school-wide queries | S0 → **mitigated H3** | `Authorization::ResourceScope` + SchoolScoped; regression tests |
| R-50 | Integrity | Shared tables lacked composite ancestry FKs | S1 → **mitigated H3** | Staged then validated composite FKs; preflight rake |
| R-51 | Drafts | Idempotency key alone could open another actor’s registration draft | S0 → **mitigated H3** | Actor+school+org bind; expiry; completed_steps |
| R-52 | Identity | Staff invite accept did not link `StaffMember.user_id` | S1 → **mitigated H3** | `target_staff_member_id` + acceptor link |
| R-53 | Import | Bulk import/export used ordinary manage permissions | S1 → **mitigated H3** | `imports.run` / `exports.run`; preview-before-confirm for students |
