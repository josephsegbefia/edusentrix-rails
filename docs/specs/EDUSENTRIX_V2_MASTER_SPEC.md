# EduSentrix V2 — Product & Engineering Master Specification

**Version:** 0.2.4 · **Date:** 2026-12-11 · **Status:** Feature-driven implementation in progress; discovery CLOSED; ED2-01A CLOSED; marketing CLOSED; ED2-02/03 functionally accepted locally; ED2-04 Core **CLOSED (local)** via ED2-04H; ED2-05 communications engine **delivered for owner review (local)**  
**Owner:** Appsentrix · **Target:** Africa-first · **Implementation:** Separate Ruby on Rails application  
**Current checkpoint:** **ED2-07B+ RESET CLOSED (local)** — previous School Day feature removed; owner OrbStack DB migration `20261211140000` applied (zero `school_day_*` schema). Timetable foundation (ED2-07A/B) preserved; generation remains unavailable until a new School Day foundation is separately designed and authorized. See `ED2-07B-PLUS-RESET_CLOSURE_REPORT.md`.

## 0. Authority, decision status and change control

This document is the controlling V2 product baseline. It records the owner's explicit requirements and the proposed architecture developed during planning. It is not evidence that any V2 feature is implemented. Preserve the V1 application and specifications as read-only discovery sources; do not overwrite or silently translate them. Where V1 and this document differ, the V2 direction controls, but any unresolved business rule or irreversible migration decision needs owner review.

- **REQUIRED**: owner-directed requirements and necessary safety constraints; not optional implementation choices.
- **PROPOSED**: design and technical defaults for validation during discovery or a proof of concept; not final approval of providers, prices or detailed scope.
- **OPEN**: decisions requiring evidence and/or explicit approval. No agent may silently resolve a material open decision.
- Every requirement, legacy capability, implementation slice and test must have a stable ID, traceable evidence and an acceptance outcome. Record changes in a decision ledger; do not change the product direction by editing code alone.

### Owner-directed decisions (baseline)

| ID | Required direction |
|---|---|
| D-001 | Rebuild EduSentrix using Ruby on Rails, with independently adoptable school solutions; preserve valuable V1 functionality and improve usability. |
| D-002 | Build for Africa, not Ghana alone; internationalize identity, institutional structure, curricula, language, finance and integrations. |
| D-003 | Distinct experiences for school owner, school administrator, bursar/accountant, teacher and parent; preserve appropriate student and platform operator roles. |
| D-004 | Invite users by SMS, not email. Passwordless sign-in using phone number and OTP. |
| D-005 | Mature bidirectional school email service: parents can email their connected schools and receive threaded replies through EduSentrix. |
| D-006 | Both existing mobile products, Konect and EduSentrix Learn (in development), connect to the new Rails backend; plan both from the outset. |
| D-007 | Modern Violet visual identity; premium, playful yet serious, exciting, beautiful, modern, snappy and approachable experience. |
| D-008 | Own reusable design system and custom consistent controls, including dropdowns and date pickers; stepped wizards rather than daunting long forms. |
| D-009 | Beautiful purposeful loading states; long jobs display meaningful progress and completion/failure feedback even after navigation. Mature centralized toast system. |
| D-010 | Relevant authorized data changes appear immediately on frontends without manual refresh, including changes by others, integrations and background workers. |

## 1. Product vision and boundaries

Everything your school needs. Only what your school needs. EduSentrix is a modular operating platform for educational institutions, with one shared foundation and separately adoptable solutions. A small school must be able to onboard for one task, without being required to configure an entire ERP. A large institution must be able to expand into a complete integrated workflow. Simplicity, accessibility, data integrity and low-bandwidth usability are product requirements.

The ecosystem consists of EduSentrix Web, Konect (school operations and family communication), EduSentrix Learn (learning, practice and tutoring), and a separately authorized Appsentrix platform operations interface. No forced app installation for school or parent web/email/SMS participation. The existing V1 system remains operational as appropriate until safe replacement; no big-bang migration or automatic shutdown.

Success metrics to baseline during discovery: time to first useful outcome by solution, onboarding completion, time to common tasks, independently activated solutions, active institutions and personas, payment reconciliation accuracy, OTP delivery and completion, communication delivery, support burden, job recovery rate, real-time update latency and adoption/retention. Targets require measurement and owner approval.

## 2. Solution catalog and priority

P0 = foundation required before commercial launch; P1 = first commercial release candidates, each independently releasable after acceptance; P2 = expansion, not discarded. Sequence is proposed, not a guarantee of scope or timeline.

| ID | Solution | Scope to preserve or improve | Priority / minimum dependencies |
|---|---|---|---|
| S-00 | Core | Organisations, schools/branches, identity, people, guardians, academic periods, settings, permissions, imports, audit, localization, modules | P0; minimal setup per solution |
| S-01 | Timetable | Draft/version/publish, deterministic constraints, conflict checks, teachers/classes/subjects/rooms, availability, workload, substitutions, manual editing, export, notifications | P1; Core + relevant scheduling reference data only |
| S-02 | Finance | Fees, invoices/items, installments, partial payments, allocation, credits, waivers, discounts, scholarships, receipts, arrears, cash, reconciliation, expenses, payouts and approvals, audit, reporting | P1; Core + student/payor and financial setup; no timetable/curriculum requirement |
| S-03 | Connect | Email, SMS, inboxes, notices, announcements, templates, communication preferences, deliveries, replies and assignment | P1; Core + authorized participants; baseline invitation/operational messaging is P0 |
| S-04 | Attendance | Student/staff attendance, session rules, summaries, corrections and notifications | P1; Core + applicable rosters; no Timetable subscription required |
| S-05 | Admissions | Applications, review, offers, enrollment, imports, documents and fees when Finance is enabled | P1; Core; optional Finance integration |
| S-06 | Academics | Grading policies, plans, gradebooks, weighted assessments, score validation, approval, report cards, student profiles, history, progression, examination scheduling/invigilation and question banks | P1 basic assessments/results; P2 advanced exams; Core + academic configuration |
| S-07 | Teaching | Curriculum, schemes, lesson plans/notes, reviews, class journal, coverage, resources and AI-assisted drafts | P2; Core + relevant academic reference data |
| S-08 | Workforce | Staff records, duties, delegation, HR, approvals and payroll expansion | P2; Core |
| S-09 | Library | Catalog, borrowing, returns, inventory | P2; Core |
| S-10 | Commerce | School store, supplies and related workflows | P2; Core; optional Finance integration |
| S-11 | Learn | Separate mobile learning product: Explore, Daily Quest, Learn screen, Leo Tutor, curriculum-aligned activities, practice, progress and achievements | API/identity contracts P0; integration ongoing; full expansion P2, existing mobile development preserved |
| S-12 | Intelligence | Contextual Leo AI, explainable insights, authorized drafts, automation and defensive security assistance | Interfaces P0; feature expansion P2 |

Other V1 capabilities to classify in ED2-00: video meetings, community polls, fundraising, demo sandboxes, operational sales/proposals and any additional discovered functionality. No item is removed simply because absent from this initial table. Consolidate overlapping navigation into task-oriented workspaces instead of replicating each page.

### Independent adoption (MOD-01 through MOD-05)

- Each paid solution has a documented minimal onboarding path, required data and optional integrations. Core does not force irrelevant setup. Finance-only must function without Academics/Timetable; Timetable-only without Finance/guardian setup; Connect-only without assessments. Reference data may be shared independently of a paid module.
- Entitlements are enforced server-side on web, API, background jobs, export and real-time subscriptions. Navigation reflects active modules and permissions but hiding a menu is not authorization. Reject unknown feature keys; production enforcement is fail-closed with audited operational controls.
- Activation is confirmed only after applicable commercial checks; new modules reuse authorized records. Deactivation preserves data, with explicitly defined read/export/retention behavior and no accidental destruction. Cross-module optional features degrade gracefully.
- A Solutions Centre explains value, prerequisites, pricing, trials, usage and activation in plain language. Commercial plans, bundles, term/month/year pricing and usage metering for SMS/AI are proposed; prices are OPEN.
- Operational security notices and account invitations cannot depend on purchasing Connect. Separate platform subscription billing from school financial records and payments.

## 3. Institutions, people and authorization (TEN / IAM)

**TEN-01:** Proposed hierarchy: organisation (owner/governing body) → schools → optional campuses/branches. Single-school setup stays simple. Model a single global identity with scoped memberships; students/staff/guardians are business records and need not always be login identities. Explicitly model enrollment history, guardian relationship authority, class assignments and delegated responsibilities.

**TEN-02:** Tenant isolation is enforced in every query, service, API, background job, file access, search index, event, cache and export. Use explicit scoped foreign keys/constraints and authorization policies; PostgreSQL row-level security is an OPEN defense-in-depth option. Platform operators have distinct roles, controlled support access and audit; never grant broad school access implicitly.

| Persona | Main experience / scope |
|---|---|
| School owner | Organisation/school performance, enrolment, financial summaries, subscriptions, budgets, approvals, oversight; explicit sensitive-record permissions |
| School administrator / headteacher | School operations, people, academics, approvals, inbox, configuration |
| Bursar/accountant | Invoicing, collections, reconciliation, expense and finance reporting; cashier/finance manager presets |
| Teacher | Today's classes, attendance, timetable, lesson planning, gradebook, communications scoped to assignments |
| Parent/guardian | Linked children's school information, fees, reports, attendance, messages; one account across schools |
| Student/learner | Age-appropriate academic/learning access; no mandatory phone ownership for younger learners; guardian-mediated activation design pending |
| Other employees | Configurable presets e.g. admissions officer, department head, librarian, receptionist |
| Appsentrix platform operator | Institutions, markets, billing, support, communication health, security, jobs, sales and system health; audited support access |

**IAM-01:** Phone number normalized internationally (E.164), verified unique canonical sign-in identity, email optional for communication. Support international country selector, multiple school/role contexts, explicit active context switching. No email-based invitation or password sign-in for school personas. OTP transport/provider and operator-specific stronger authentication design remain OPEN.

**IAM-02:** SMS invitation: authorized inviter creates scoped invite with target verified phone, intended role, expiry, revocation and audit; send via provider adapter; user follows invite and verifies exact phone; atomic single-use claim grants intended membership. Existing identities gain membership without duplication. Track queued/sent/delivered/failed/expired/revoked/accepted, resend and safe rotation. A link alone cannot grant membership. Bulk invitation previews, limits and cost awareness. No live SMS until acceptance and provider approval.

**IAM-03:** OTP generation/verification through approved service or reviewed implementation; short expiry, bounded attempts, cooldowns, per-number/device/IP rate limits, anti-enumeration, abuse/cost controls, no raw OTP in logs, replay prevention, session rotation/revocation, mobile secure token storage. Handle SIM swap/recycled numbers, lost numbers, verified number changes and recovery through documented review; never auto-merge ambiguous accounts. Require stronger passwordless step-up for privileged access and sensitive financial/permission changes (passkeys or other reviewed factor; provider OPEN). Audit all changes. SMS alone insufficient for high-risk actions.

**IAM-04:** Roles as presets, granular permissions in plain English, scoped grants/revocations, separation of duties, access changes effective server-side immediately, revoke stale sessions/subscriptions as necessary. Role switching must clear unauthorized cached records. Test forbidden actions across both tenants and roles.

## 4. African-first localization (LOC)

**LOC-01:** Country, curriculum, language, time zone, institutional structure and currency are separate configuration dimensions. No Ghana-only defaults embedded in shared logic. Country packs describe country codes, phone validation, currency, payment/SMS adapters, address formats, locale, calendar defaults and regulatory readiness. Curriculum packs describe grade naming, subject structure, grading and academic rules; support national, international and school-defined curricula. Ghana, Nigeria, Kenya, Senegal, Côte d’Ivoire and South Africa are candidate packs, not an approved commercial launch order.

**LOC-02:** Internationalized strings and locale-aware formatting; support French, English and extensible Portuguese/Swahili/Arabic and other languages. Unicode, appropriate font fallbacks, right-to-left support, local date/time formats and IANA time zones. No hardcoded English-only layout constraints. Country and curriculum content must be verified with authoritative sources before activation.

**LOC-03:** Store explicit currency and integer minor-unit amounts, use currency-specific exponents and exact decimal arithmetic when needed; no blanket multiplication by 100. No summing across currencies without explicit reporting conversion rules. Provider-specific settlement currencies, banking fields and transaction references handled in adapters.

**LOC-04:** Mobile-first, lightweight pages/assets, low-data access, printable and downloadable documents, resumable imports, shared-device safety, clear offline status and supported offline attendance/grade drafts. No offline posting of final financial or approval actions without online confirmation. Country launch gates include provider contracts, deliverability, privacy/child-data requirements, payment and settlement checks, local academic validation and support readiness. No unverified claim of pan-African coverage.

## 5. Financial and academic integrity (FIN / ACA / TIM)

**FIN-01:** Extract V1 business rules for fee structures, invoice items, installments, allocations, credits, waivers, scholarships, cash/manual payments, receipts, refunds/reversals where supported, expenses, closure, reconciliation, payout approvals and ledger entries. Explicit invariants: atomic posting, idempotency and uniqueness, auditable corrections (not destructive edits), balance reconciliation, currency correctness, source attribution, separation of duties and permissions. Never treat provider redirect or unverified webhook as payment confirmation. Use signed verified webhooks, durable inbox/outbox and replay-safe processing. Duplicate and out-of-order provider events must not double post. Payment providers proposed: Paystack, others based on each market; no provider selection guaranteed.

**FIN-02:** Consolidated Finance workspace: overview, invoices, payments, expenses, reconciliation and reports. Full double-entry accounting/payroll is a separate scope requiring accounting review, not assumed parity with the existing transaction ledger. Existing payout and platform-fee rules (including any historic fee caps) must be extracted and reviewed before migration; no silent change to existing obligations.

**ACA-01:** Extract assessment plans, grading policies, weight/rounding and missing-score rules, score submission, homeroom contribution, approval/release, report snapshots, historical results, attendance and promotion. Support policy versions and configurable grading, not hardcoded Ghana rules. Released records must have traceable correction/re-release paths. Preserve academic integrity on migration. No AI automatically alters final grades.

**TIM-01:** Use deterministic constraint validation for schedules (teacher/class/room collisions, availability, workload, duration, breaks and locked periods); AI can assist requirements and explanation but cannot replace correctness checks. Support draft, validation, publication and version history. Advanced solver choice OPEN. Background job progress and explicit infeasibility results; never publish invalid schedules.

## 6. Communications and email (COM)

**COM-01:** First-class bidirectional email. Each school gets an EduSentrix-managed virtual mailbox/alias, optionally departmental addresses for admin, finance and admissions. Proposed pattern: `school-slug@schools.edusentrix.app`; final domain/address format and DNS ownership OPEN. Optional verified school-owned domains later. Parent may send email from existing external email client or compose from an authorized EduSentrix interface; EduSentrix receives, routes to correct school/department and threads replies; authorized staff reply from shared inbox; external reply reaches original sender and subsequent messages remain in thread. Parent should not need app installation.

**COM-02:** Shared inbox: assignment, internal notes (never external), unread/status, search, attachments, history, templates, acknowledgements, delivery/bounce/suppression management, reminders, escalation, optional AI draft assistance. Inbound email identity is not proof of guardian entitlement; verify association separately and route unknown/untrusted senders to restricted review. No automatic disclosure of student or financial data to unverified addresses; use authenticated links for sensitive details.

**COM-03:** Provider-authenticated inbound delivery; trusted envelope recipient; tenant-scoped opaque reply tokens bound to thread/school/department; validate recipient/thread/sender context together; dedupe by message/provider identifiers; safe threading via message IDs and token; reject/quarantine mismatches. Sanitize HTML, restrict file types/sizes, malware scan, avoid tracking/remote content by default, prevent reply loops. Signed outbound callbacks and suppression/preference handling. SPF/DKIM/DMARC and bounce health verified before production. Durable store, queue, retry/backoff, dead-letter and operator triage. Proposed Rails Action Mailbox + Action Mailer + transport adapter; evaluate providers in ED2-05.

**COM-04:** Unified communications model supports operational and bulk email, SMS, in-app and push, with country-appropriate providers, audience snapshots, templates, delivery state, consent/preferences and rate/cost controls. WhatsApp/video optional expansions, not prerequisites. Never send real invitations, emails or notifications during discovery or tests without authorization.

## 7. Mobile ecosystem (MOB)

**MOB-01:** Rails is shared business backend for Web, Konect and EduSentrix Learn. Versioned JSON API (proposed `/api/v1/`), separate client contracts, authentication, permissions, scoped entitlements, pagination, stable identifiers, consistent errors and compatibility/deprecation policy. Design API alongside each module, not after all web development. Keep client release cycles independent. Use OpenAPI or equivalent executable contract (proposed).

**MOB-02:** Konect retains parent/teacher/admin experiences and plans accountant/owner interfaces. Preserve existing UI and functionality where viable; audit actual separate mobile repo before deciding rewrite vs adaptation. Include role switching, secure session storage, push notifications and offline/reconnect handling.

**MOB-03:** Learn remains a distinct student learning app: Explore, Daily Quest, Learn screen, Leo Tutor, curriculum/content, practice, progress and achievements; actual implemented scope needs source audit. Learning identity, guardian consent, authorized teacher assignment, curriculum alignment, learning progress sharing and entitlement integration must be designed from start. Independent learners whose school is not a customer is a PROPOSED commercial option, not an approved requirement. No mandatory student phone ownership for children. Do not expose other students' information or unrestricted school financial/administrative data.

## 8. Premium visual system and usability (UX)

**UX-01:** Approved Modern Violet identity. Premium, playful yet serious, approachable, exciting, visually polished and snappy. Neutral surfaces dominate operational screens; violet for primary brand/actions, accents for solution identity. Light-first, fully supported dark mode proposed; retain consistency across school web, Konect and Learn. Learn can be more expressive; finance and sensitive actions remain calm and professional. Avoid excessive glass/glow and motion. School branding controlled on appropriate parent-facing pages, documents and email (proposed).

| Token | Baseline value | Status |
|---|---|---|
| Primary violet | #6D28D9 | Approved visual direction |
| Deep violet / bright violet | #4C1D95 / #8B5CF6 | Proposed supporting tokens |
| Ocean cyan / warm gold | #0E7490 / #F5B942 | Proposed supporting tokens |
| Soft lavender | #EDE9FE | Proposed |
| Porcelain / white | #F8F7FC / #FFFFFF | Proposed |
| Deep ink / slate | #19152A / #686477 | Proposed |
| Border / midnight | #E5E7EB / #13111C | Proposed |
| Success / warning / danger / info | #15803D / #B45309 / #B91C1C / #1D4ED8 | Proposed semantic tokens; contrast validate |

Proposed typography: Plus Jakarta Sans headings, Inter body, multilingual Noto fallbacks; Lucide icons; 4px spacing scale, 8px button radius, 12px card radius, 16px modal radius, accessible touch targets. Konect cyan-led and Learn violet/gold adaptations proposed, pending existing asset audit. No automatic mobile rebrand before visual review. Logo concepts not approved artwork.

**UX-02:** Build EduSentrix UI as one reusable, documented, versioned design system before feature proliferation. Canonical machine-readable design tokens generate web CSS/Tailwind and mobile equivalents; platform-specific implementations share rules, not necessarily code. Proposed web ViewComponent + Stimulus/Turbo + Tailwind; selective React for specialized interactive interfaces. Own dropdown, searchable combobox, multiselect, date/date-range/time pickers, academic period and country/phone controls, OTP, currency, inputs, buttons, tables, filters, pagination, dialogs, drawers, tabs, popovers, tooltips, badges, cards, charts, empty/error states, uploaders, inbox, progress/task/toast/notification patterns. Use vetted accessibility primitives where appropriate; no requirement to reinvent browser internals. No ad-hoc raw native select/date widgets in product UI where approved controls exist; maintain semantic inputs/accessibility fallback.

**UX-03:** Living interactive Design Studio is visual and interaction source of truth; component variants normal/hover/focus/disabled/loading/error/empty, keyboard/focus management, screen reader labels, mobile/tablet/desktop, light/dark, long localized strings/RTL and reduced motion. Target WCAG 2.2 AA, validated in actual implementation. Prefer clear language, contextual help, guided onboarding, purposeful empty states, short workflows, visible next action. Persona/entitlement-aware navigation; consolidated People, Finance, Academics, Connect etc. Proposed global search/command palette, detail drawers, saved views and recently viewed, scoped by permissions.

**UX-04:** Avoid long complex forms. Reusable stepped wizard with step validation, conditional steps, back/forward, review, draft persistence, resume across authorized devices, expiry, unsaved-change protection, duplicate-submit prevention and recovery. Server remains source of truth; do not persist sensitive OTP/payment secrets in drafts. Simple operations remain simple forms. Accessibility and mobile navigation must be tested.

**UX-05:** Context-specific loading: layout-matched skeletons, button pending state, page progress, upload per-file progress, background stages, unobtrusive refresh and meaningful empty/error states. Avoid layout shifts, double submissions and fake progress. Reduced-motion alternative, performance on low-end hardware, no decorative delays. Proposed short animation timings (80–300ms common interactions); validate during Design Studio.

## 9. Durable tasks, toasts and notifications (TASK / NTF)

**TASK-01:** Long-running imports, exports, timetable solving, invoice generation, report cards, AI jobs and bulk dispatch execute asynchronously on server. Persistent user-facing task record distinct from execution queue; tenant, actor, permission scope, lifecycle, measured progress/stage, heartbeat, outcome, timestamps and result reference. State machine: queued, preparing, processing, finalizing, completed, failed, partially completed, retrying, cancelled where safe. Unknown work uses honest stage/indeterminate progress. No fake percentages. Retry/recovery with bounded attempts, idempotency, checkpoints, stale-job detection, cancellation semantics and operator visibility. Survive page changes, browser refresh, logout and service restarts subject to durable infrastructure; status recovers on next sign-in.

**TASK-02:** Global Task Centre available from all relevant workspaces, list active/history, progress, result links, errors and authorized retry/cancel; live task updates on web/mobile. Users keep working without holding a request open. Completion/failure creates persistent event and notification, plus contextual toast if online; push/email/SMS only if appropriate and authorized. Result downloads permission-checked and expire as needed. Do not leak tasks across schools or users. Duplicate completion events do not create duplicate notifications.

**NTF-01:** Mature toast engine: success, error, warning, info, progress/completion, action links, safe undo, deduplication, priority, queue/stack limits, timing, pause/focus, accessible announcements, dismissal and responsive placement. Same task toast may update instead of spawning many. Critical notices stay discoverable. No false success before server confirms sensitive operation. Undo only when explicitly supported, authorized and safe.

**NTF-02:** Separate persistent Notification Centre with unread/read state, preferences, links, history and authorized recipients. Toast = immediate feedback; Task Centre = job lifecycle; Notification Centre = durable events. Shared event infrastructure. Completion must notify even after user navigates; after app close, persistent inbox and authorized push are the recovery path (not a promise of delivery when devices/providers are offline).

## 10. Real-time and responsiveness (RT)

**RT-01:** All relevant authorized views automatically reflect committed data changes, including current user, other users, webhooks, background jobs and connected mobile apps. No manual reload needed. Update list/detail, totals, indicators, tasks, notifications, membership/entitlements and derived views consistently. Existing unsaved edits must not be overwritten; show conflicts and resolution paths. Define per-view event or invalidation coverage as feature acceptance.

**RT-02:** Proposed Action Cable + Turbo Streams for web, authenticated versioned event subscriptions and query invalidation/re-fetch for Expo clients. Durable transactional outbox written in same transaction as business data, after-commit delivery, idempotent event processing, version/cursor tracking and retry. Event schema: event ID, event type/version, tenant/record scope, record revision, occurrence time, minimal authorized data/reference. Never broadcast confidential payloads to broad channels. Subscription authorization and reauthorization/revocation, per-tenant/cache context, device logout/role-switch cleanup.

**RT-03:** Reconnect/backoff, missed-event catch-up via cursor or authoritative snapshot, out-of-order/duplicate handling, bounded fallback polling or revalidation, app foreground refresh, explicit offline/reconnecting/sync indicators. Reconcile derived caches and stale views; no need for manual refresh. Live means low-latency while connected, not zero latency or guaranteed instant delivery while offline. Proposed test target p95 <= 2 seconds from committed representative mutation to relevant connected UI on a defined test network; validate/adjust based on measurements and market conditions. Do not block financial writes on a client socket.

**RT-04:** Optimistic UI only for low-risk reversible changes with rollback (read notifications, preferences, bookmark). Financial posting, final grades, payout, approvals and permission changes show pending until server confirmation. Concurrency via optimistic locking/version checks or appropriate transaction locks; do not silently overwrite. Presence/collaboration optional expansion, conflict handling required now.

## 11. Engineering architecture and cross-cutting quality (ENG)

Proposed baseline: Rails 8 series (pin exact supported version after validation), PostgreSQL, modular monolith with named business domains, Hotwire/Turbo/Stimulus, ViewComponent, Tailwind, selective React, Solid Queue, Solid Cache, Action Cable, Active Storage/S3-compatible object storage, Action Mailbox and Action Mailer, **self-hosted on Appsentrix-controlled Hetzner infrastructure with Docker; Coolify preferred for evaluation (Kamal remains scaffold alternate)**. Expo apps remain native React Native clients. Exact authentication provider, **server capacity/topology/regions**, storage product, SMS/email/payment providers, scheduler and infrastructure sizing OPEN — see `docs/architecture/ED2_HOSTING_AND_DEPLOYMENT_ARCHITECTURE.md`. No unnecessary microservices. Keep business rules in shared server services/policies rather than web/mobile controllers. Define domain boundaries and avoid cyclic solution dependencies.

**ENG-01:** Database constraints, transactions, explicit tenant scope, migration strategy, reliable background tasks/outbox, secure file access and encrypted transport/storage, secrets management, **Hetzner self-hosted operations**, backups with **PostgreSQL PITR**, **encrypted off-server copies**, **tested restore**, observability, incident response, vulnerability scanning, audit trails and data retention. Protect children and families; assess country-specific privacy and consent requirements. No real PII in demo/test environments, prompts or logs.

**ENG-02:** Stable error contracts, accessibility, performance budgets (bundle, payload, queries and response times to be defined after baseline), efficient pagination/filtering, indexes, caching and responsive design. Production monitoring for jobs, provider health, real-time delivery, billing, security and entitlement drift. Platform admin includes institutions, markets, billing, support, communications, system health, AI operations, sales and demo environments.

**ENG-03:** Leo AI contextual assistance, not required for core operation. Provider abstraction, data minimization, policy-gated retrieval, consent and age-appropriate controls, prompt-injection defense, evaluation, cost/usage limits, human review for consequential outcomes. No autonomous alteration of grades, fees, permissions or payouts. Defensive security monitoring may suggest/assist response, with human-approved high-impact actions.

**ENG-04:** Automated unit, domain, integration, contract, tenant isolation, event/reconnect, accessibility and browser end-to-end tests; mobile contract/acceptance and representative low-bandwidth testing. Security-sensitive and financial release gates require explicit evidence; no PASS from static inspection alone. Verify UI against approved Design Studio. No real provider dispatch/deployment/data mutation without approved gate. Use Cursor agents in scoped slices, report changed files, test commands/results and remaining blockers. Never claim tests executed if not run.

## 12. V1 evidence and traceability (DISC)

Source snapshot supplied: `edusentrix-web-nextjs copy(20261208-095503).zip`. The following were directly inspected at targeted file/heading level for this baseline; the inventory is not exhaustive and does not verify runtime behavior.

| Source path relative to V1 root | Direct observation | Required follow-up |
|---|---|---|
| `src/models/User.ts` | IUser has required email, optional phone; legacy role/school hints deprecated in favor of memberships | IAM model and migration, verify schema/auth routes |
| `src/models/School.ts` | `SchoolType` is `Basic` or `SHS` | International institution and curriculum model |
| `src/lib/invitations/channel.ts` | Ghana normalization imported; feature state returns disabled, with S2/S3 readiness comments | Verify current SMS activation paths and safe dispatch gate; do not treat as live |
| `src/lib/phone/ghana.ts` | Ghana +233/local-digit normalization | Global phone handling and legacy mapping |
| `src/lib/fees/money.ts` | Major/minor conversion by 100 and GHS/en-GH defaults | Currency exponent audit and exact arithmetic |
| `src/lib/email/services/process-inbound-email.ts`; `src/lib/email/attach-unrouted-inbound.ts` | Token-based thread lookup observed alongside school routing; latter looks up by token | Validate tenant consistency in complete call graph; possible concern, not demonstrated exploit |
| `package.json` | Next.js app, test scripts including Konect and regression | Inventory and execute only in isolated approved environment |

Legacy specification sources present in archive (headings reviewed; full rules extraction pending):
- `ACADEMIC_ASSESSMENT_REPORT_CARD_ENGINE_SPEC.md`
- `STUDENT_ACADEMIC_PROFILE_SPEC.md`
- `EXAM_SCHEDULING_INVIGILATION_ENGINE_SPEC.md`
- `edusentrix-communications-engine-spec.md`
- `SUBSCRIPTION_BILLING_SPEC.md`
- `EDUSENTRIX_SUBSCRIPTION_TERM_COVERAGE_SPEC.md`
- `EDUSENTRIX_SUBSCRIPTION_MANAGEMENT_SPEC_FINAL_REBUILD.md` (includes mobile/entitlements and hardening addendum)
- `edusentrix-lesson-notes-spec.md`
- `edusentrix-subject-aware-lesson-content-intelligence-engine-spec.md`
- `LESSON_NOTES_APPROVAL_WORKFLOW_PLAN.md`, `LESSON_NOTES_IMPLEMENTATION_PLAN.md`, `UPLOADTHING_MIGRATION_PLAN.md`, `AGENTS.md`, `README.md` and other docs to inventory.

ED2-00 must read code, specs, tests, routes, models, services, jobs, migrations/scripts and UI; distinguish implemented, partial, planned-only, deprecated, unreachable, unknown and externally dependent. Every row in traceability matrix includes stable ID, persona, workflow, domain, evidence path/line and snapshot ID, current state, decision keep/improve/consolidate/defer/remove-candidate, reason, V2 requirement ID, priority, dependencies, tests, migration implications, open questions and approval state. No deletion or business-rule discard without approval. Resolve conflicts between spec and runtime evidence explicitly.

Separate Konect and Learn repositories have not been provided/inspected here; archive contains Konect backend contract evidence, not proof of complete mobile UI. Do not assume that every existing feature is functional. No live infrastructure, production data or external providers verified; no tests executed for this baseline.

## 13. Migration and rollout (MIG)

Maintain V1 separately, critical fixes only as appropriate. Map MongoDB IDs and records to PostgreSQL with stable crosswalk, versioned migration scripts, dry runs, duplicate/identity resolution queue, integrity checks and reversible staging rehearsal. Preserve guardian authority, membership, historical academics, documents, permissions, email conversations, subscription obligations and financial transaction references. Reconcile invoice items, balances, allocations, credits, payments, refunds and currency per school before cutover. Never reset production or assume email-to-phone identity matches. Plan delta capture, freeze/cutover window, backups, rollback limits (especially post-cutover payments), user communication and operational ownership. No dual writes without approved consistency strategy. Pilot modules with isolated schools and country readiness, release independently as accepted. Data retention/export and end-of-life process require owner approval.

## 14. Roadmap and gates

| ID | Stage | Required outcome before gate |
|---|---|---|
| ED2-00A | Legacy inventory | Reproducible snapshot and read-only evidence inventory, initial feature traceability and gaps |
| ED2-00B | Business-rule extraction | Finance, academic, timetable, communication, subscription, IAM and other domain invariants with evidence and regression cases |
| ED2-00C | Product/architecture decisions | **CLOSED** — accepted via ED2-00-M |
| ED2-00-M | Discovery acceptance | **CLOSED** 2026-12-08 — Groups A–H approved; see `docs/reports/ED2-00-M_ARCHITECTURE_ACCEPTANCE_REPORT.md` |
| ED2-00-M | Discovery acceptance | Owner reviews reconciled master spec, traceability, gaps, proposed decisions and approved initial scope; no silent feature loss |
| ED2-01A–L | Design Studio | Brand, tokens, foundations, advanced controls, shells, wizards, loading/motion, toasts, tasks, persona layouts, mobile alignment, acceptance |
| ED2-02 | Rails foundation | Repository, DB/tenancy, audit, storage, event/outbox/real-time, queue/tasks, notification, API skeleton, test harness — **02A–G locally verified; awaiting owner closure; observability expansion optional** |
| ED2-03 | Identity/permissions | OTP and SMS invitation proof of concept, sessions, school owner onboarding, step-up/recovery, roles and isolation tests — **next authorized phase after ED2-02 closure** |
| ED2-04 | Core school workspace | People, academic structure, imports, guided onboarding, country packs, minimal module setup |
| ED2-05 | Communications | Inbound/outbound mail and SMS, secure routing, shared inbox and delivery recovery |
| ED2-06 | Commercial foundation | **A–I local delivery — owner review** · Entitlement sync, Solutions marketplace, SaaS billing, drafts/trials scaffolding, usage allowance interfaces |
| ED2-07 | Timetable | Validated standalone solution and pilot gate |
| ED2-08 | Finance | Validated finance/collections, ledger reconciliation and country payment gate |
| ED2-09 | Attendance/admissions | Independently usable solutions and optional integrations |
| ED2-10 | Academics | Grading, assessment, results, reports and progression |
| ED2-11 | Mobile integration checkpoint | Konect and Learn contracts and role-specific E2E verification; integration work starts in earlier phases |
| ED2-12 | Expansion | Teaching, advanced exams, workforce, library, commerce as prioritized |
| ED2-13 | Intelligence | Leo and defensive monitoring, safety/evaluation controls |
| ED2-14 | Migration/rollout | Rehearsals, security and performance acceptance, country launch readiness and controlled cutover; planning starts ED2-00 |

ED2-01 sub-slices: A brand, B tokens, C foundation components, D advanced controls, E shells/navigation, F wizards, G loading/motion, H toasts/notifications, I task centre, J persona dashboards, K mobile alignment, L interactive studio acceptance. Design prototypes do not prove production durability or real-time functionality. Commercial and mobile integration gates apply to each independently released solution rather than waiting until ED2-14.

## 15. Definition of done and manual acceptance

Every slice: explicit scope, traceability, design reference, risk/decision notes, changed files, automated checks and results, manual checklist where applicable, remaining gaps, GO/NO-GO recommendation. Owner acceptance required at named manual gates. A missing test or unavailable environment is reported, never marked passed. Every relevant business feature must prove: tenant/role/entitlement isolation, actual server authorization, committed event updates without refresh in two authorized clients, missed-event recovery and denied unauthorized subscriptions; accessible UI and proper loading/empty/error states, responsive/light/dark, wizards where useful, durable jobs where relevant, notification feedback, data integrity, no unapproved live action.

Representative release scenarios: SMS invite existing/new identity, wrong-phone and expired invite; two schools cannot see each other's mailbox/events/files; inbound email and reply round-trip with thread mismatches quarantined; one school adopts only Timetable, another only Finance, neither forced through unrelated setup; payment webhook duplicates post once, authorized dashboard updates automatically; long import continues after navigation/restart and completes with notification; disconnected client catches up; concurrent edit conflict is surfaced; child learning records visible only to authorized users; both mobile contracts pass. Any serious isolation, accounting, authentication or data-loss defect blocks release.

## 16. Open decision register (initial)

| ID | Decision pending | Gate |
|---|---|---|
| O-01 | V2 repository location/name and legacy reference path; exact Rails/Ruby/PostgreSQL version pins | ED2-00/02 |
| O-02 | OTP verification and SMS provider(s), passkeys/step-up, secure recovery, child learner identity | ED2-03 |
| O-03 | Organisation/campus semantics and full role/permission matrix | ED2-00C |
| O-04 | First launch countries, languages, curriculum packs, market-specific regulatory review | ED2-00C / market gate |
| O-05 | Email provider, alias/domain pattern, inbound security design and DNS ownership | ED2-05 |
| O-06 | Payment providers, finance invariants, legacy fee policy, accounting scope and local settlement | ED2-08 |
| O-07 | Pricing, module limits, trials, grace/read-only and subscription lifecycle | ED2-06 |
| O-08 | Konect and Learn repo evidence, mobile reuse plan, independent Learn consumer offering | ED2-00C / mobile gate |
| O-09 | Exact supporting tokens/fonts/logo, mobile branding, accessibility/performance budgets | ED2-01 |
| O-10 | Infrastructure on Hetzner (self-host); Coolify vs Kamal; queue/cable sizing; backup/PITR/restore; telemetry | ED2-02 / 00-M |
| O-11 | Scheduling solver and advanced scheduling/exam scope | ED2-07/10 — hybrid Ruby + optional CP-SAT **approved** (ED2-07B+); engine implementation remains ED2-07C; exam advanced scope still open |
| O-12 | Data migration ownership, pilot/cutover order, financial reconciliation and rollback | ED2-00C/14 |

## 17. Change log

- 0.1.0 (2026-12-08): initial master baseline from approved planning conversation and targeted legacy archive inspection; ED2-00A kickoff prepared. No application code implemented; detailed discovery and manual approval outstanding.
- 0.1.1 (2026-12-08): checkpoint status only — ED2-00A closed under conditional owner acceptance; ED2-00B business-rule catalogues delivered for review. No change to D-001–D-010 or solution priorities.
- 0.1.2 (2026-12-08): owner authorized **feature-driven development** (P-DEV-001). ED2-01A remains CLOSED. ED2-01B remains awaiting acceptance with open M1 selection defects. **ED2-WEB-01** marketing website authorized/implemented. Design Studio retained as living catalogue; isolated Studio acceptance cycles no longer block application features.
- 0.1.3 (2026-12-08): **ED2-WEB-01-H1** — illustrated editorial marketing direction; public light-mode-only (dark deferred via P-MKT-001); homepage consolidated to seven sections; enquiry confirmation integrity strengthened.
- 0.1.4 (2026-12-08): **ED2-WEB-01-H2** — illustrated FAQ redesign and section visual polish; owner mandate to preserve all existing illustrations.
- 0.1.5 (2026-12-08): **ED2-WEB-01 CLOSED** (owner acceptance). **ED2-WEB-02** authorized — dedicated solution marketing pages.
- 0.1.6 (2026-12-08): **ED2-WEB-02** implemented — `/solutions` index + six dedicated solution landings with interactive previews; awaiting owner acceptance.
- 0.1.7 (2026-12-08): **ED2-WEB-02 CLOSED** (owner acceptance). **ED2-WEB-03** authorized — product, institutional and brand marketing pages.
- 0.1.8 (2026-12-08): **ED2-WEB-03** implemented — products index/detail, Konect/Learn pages, for-schools, about, product enquiry taxonomy; awaiting acceptance.
- 0.1.9 (2026-12-08): **ED2-WEB-03 CLOSED** (owner 10/10). Marketing phase CLOSED. **ED2-02 / ED2-02A–C AUTHORIZED**.
- 0.1.10 (2026-12-08): **ED2-02A–C implemented** — platform/tenancy/identity-authorization foundation; awaiting acceptance before ED2-02D.
- 0.2.2 (2026-12-08): **ED2-04-H2** V1-informed premium academic setup and people-management corrective after F–G visual rejection; H1 shell retained; no-fake-data policy enforced for owner-managed development DB; stop before ED2-04H. See `ED2-04-H2_COMPLETION_REPORT.md`.
- 0.2.3 (2026-12-10): **ED2-04H** formal Core closure for local development (owner-authorized after H4 + manual academic setup). **ED2-05** communications foundation started (Dispatch/categories/ledger); live providers and ED2-06 still blocked. See `ED2-04H_FORMAL_CLOSURE_REPORT.md` and `ED2-05_COMMUNICATIONS_FOUNDATION_REPORT.md`.
- 0.2.4 (2026-12-11): **ED2-05B–G** shared communications engine (operations, async lifecycle, templates, recipients, preferences/suppressions, receipts, usage, management UI). Live providers and ED2-06 still blocked. See `ED2-05B-G_CONSOLIDATED_REPORT.md`.
- 0.2.5 (2026-12-11): **ED2-05** accepted for local progression; **ED2-06A–I** commercial foundation delivered (catalogue, price books, quotes, subscriptions, recorded payments, marketplace, platform admin). Ghana prices unpublished; live payments NO-GO; stop before ED2-07. See `ED2-06_CONSOLIDATED_REPORT.md`.
- 0.2.6 (2026-12-11): **ED2-06J** commercial closure (working policies; checkout journey evidence; 477/4995). **ED2-07A** Timetable foundation (domain, constraints, offerings resolver, generation decision). Timetable not operational/purchasable. See `ED2-06J_FORMAL_COMMERCIAL_CLOSURE_REPORT.md` and `ED2-07A_TIMETABLE_FOUNDATION_REPORT.md`.
- 0.2.8 (2026-12-11): **ED2-07B+ RESET** — owner-authorized complete removal of previous School Day implementation (structures, guided/week designers, planning engine, permissions, UI, schema via forward migration). Timetable consumers disconnected; generation blocked until replacement foundation. See `ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`.
- 0.2.7 (2026-12-11): **ED2-07B+** Intelligent School Day Designer (Core) — structures/revisions/activities/assignments, guided setup, deterministic planning engine, insights, generation contract `ed2-07bp.1`. Hybrid solver architecture owner-approved; solver not implemented. Stop before ED2-07C/D. See `ED2-07B-PLUS_SCHOOL_DAY_DESIGNER_REPORT.md`.
