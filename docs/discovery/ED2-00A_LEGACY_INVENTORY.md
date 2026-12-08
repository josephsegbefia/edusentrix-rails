# ED2-00A — Legacy inventory (read-only)

**Checkpoint:** ED2-00A
**Date:** 2026-12-08
**Status:** Complete for owner review (discovery only; no runtime verification)
**V2 workspace:** `/Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-rails`
**V1 source:** `/Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-web-nextjs`
**Snapshot ID:** `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`
**Short SHA:** `f87810e8` · **Commit date:** 2026-10-27 · **Subject:** `fix: class subjects 3`

## 1. Authority and method

1. Read `docs/specs/EDUSENTRIX_V2_MASTER_SPEC.md` and `docs/prompts/ED2-00A_CURSOR_KICKOFF.md` in full.
2. Verified both workspace paths exist.
3. Treated V1 as **strictly read-only**: no installs, no servers, no tests executed, no DB operations, no provider calls, no `.env*` contents opened or printed.
4. Counted source artefacts with `find`, excluding `node_modules/`, `.next/`, `.git/`, and `.env*` from inventory text.
5. Distinguished **implemented-looking code**, **partial/flagged**, **specs-only**, **deprecated**, **unknown**, and **externally dependent**. A route/model/test existing is **not** proof of production behaviour.

### Exclusions from text inventory

| Exclusion | Reason |
|---|---|
| `.env`, `.env.local`, `.env.demo`, other `.env*` | Secrets / credentials |
| `node_modules/` | Generated / vendor |
| `.next/` | Build output |
| `.git/` | VCS internals |
| Binary assets (e.g. `ex.png`, PDFs) | Non-text; noted by path only when relevant |
| OS metadata (`.DS_Store`) | Noise |

### Completeness limits

- Separate **Konect** and **EduSentrix Learn** mobile application repositories were **not** present in this workspace; only backend contracts and web management surfaces in V1 were inventoried.
- V1 working tree was **dirty** at inventory time (63 porcelain lines including modified invitation/auth files on `feat/sms-arkesel-s1`). Snapshot ID is the HEAD commit; uncommitted deltas are noted but not claimed as released behaviour.
- No production infrastructure, deliverability, or live provider status verified.
- Tests were read as evidence of intended behaviour only; **not executed**.

## 2. Snapshot identity

| Field | Value |
|---|---|
| Absolute path | `/Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-web-nextjs` |
| Git HEAD | `f87810e83069868108a49ea0498d483923962015` |
| Branch | `feat/sms-arkesel-s1` |
| Dirty tracked/untracked (porcelain lines) | 63 at inventory start |
| Porcelain list SHA-256 | `01cea77a8d039b11248f25dac2e169f944fda314c6933c722ff21128f7077f2e` |
| Package | `edusentrix-web-nextjs@0.1.0` |
| Stack signals | Next.js App Router, Clerk, Mongoose/MongoDB, Inngest, Paystack, Arkesel, LiveKit, Sonner, React Query |

Master spec also references archive `edusentrix-web-nextjs copy(20261208-095503).zip`; this inventory uses the live sibling tree above as the owner-supplied V1 path.

## 3. Reproducible counts

**Method:** from V1 root, `find <path> -type f …` with exclusions above. Pages counted as `page.tsx`; API endpoints as `src/app/api/**/route.ts`; models as `src/models/**/*.ts`.

| Asset | Count | Notes |
|---|---:|---|
| Source tree files (excl. node_modules/.next/.git/.env*) | 4068 | Approximate whole-tree inventory base |
| Models (`src/models/**/*.ts`) | 267 | Includes `models/academics/*` schema helpers |
| UI pages (`**/page.tsx` under `src/app`) | 311 | |
| Layouts (`layout.tsx`) | 30 | |
| API route handlers (`src/app/api/**/route.ts`) | 1089 | |
| Components (`src/components/**/*.{ts,tsx}`) | 629 | |
| Lib modules (`src/lib/**/*.{ts,tsx}`) | 910 | |
| Hooks | 261 | |
| Schemas (`src/schemas`) | 11 | |
| Tests (`*.test.ts(x)` / `*.spec.ts(x)`) | 189 | Primarily under `tests/` |
| Docs markdown under `docs/` | 124 | Plus 15 root `*.md` specs |

### Pages by route group / persona

| Area | `page.tsx` count |
|---|---:|
| `(app)/admin` | 117 |
| `(app)/teacher` | 75 |
| `(app)/platform` | 49 |
| `(app)/parent` | 26 |
| `(app)/student` | 13 |
| `(app)/bursar` | 1 |
| `(public)` | 12 |
| Marketing/auth/misc root | ~15 |

### API routes by top-level prefix (selected)

| Prefix | Count | Role |
|---|---:|---|
| `admin` | 493 | School operations |
| `teacher` | 159 | Teacher |
| `platform` | 109 | Appsentrix operators |
| `learn` | 85 | Learn mobile (`/api/learn/mobile/...`) |
| `parent` | 70 | Parent / Konect-oriented family API |
| `leo` | 30 | AI assistants |
| `student` | 26 | Student web API |
| `konect` | 19 | Konect admin mobile v1 |
| `webhooks` | 5 | Clerk, Paystack, Brevo, Resend, Brevo inbound |
| `cron` | 11 | Scheduled HTTP |
| `background-jobs` | 4 | Job control |
| `activation` | 2 | SMS invitation claim |
| other | remainder | auth, meetings, storage, demo, health, etc. |

## 4. Architecture summary

### 4.1 Application shape

EduSentrix V1 is a **modular monolith** Next.js application with:

- Persona workspaces under `src/app/(app)/{admin,teacher,parent,student,platform,bursar}`.
- Public flows under `src/app/(public)/` (admissions apply, SMS activation, donate, payment return, platform bootstrap).
- Large JSON API surface under `src/app/api/**`.
- Domain logic concentrated in `src/lib/**` with Mongoose models in `src/models/**`.
- Background work via **Inngest** + durable `BackgroundJob` records.
- Auth via **Clerk** middleware (`src/middleware.ts`) with membership context in MongoDB.

There is **no Organisation model**. Tenancy is **School-centric** (`School` + `UserMembership`). Bank “branch” fields exist; campus/branch institutional hierarchy is not modelled as first-class TEN-01 organisation → schools → campuses.

### 4.2 Identity and personas

**Roles** (`src/lib/roles.ts:6-14`): `platform_admin`, `school_admin`, `billing_owner`, `bursar`, `staff`, `teacher`, `parent`, `student`.

| V2 persona (D-003) | V1 evidence | Gap |
|---|---|---|
| School owner | No `school_owner` role; closest is `billing_owner` (payment setup authority) | Explicit owner oversight persona missing |
| School administrator | `school_admin` + broad admin UI | Keep/improve |
| Bursar/accountant | `bursar` role; thin `/bursar` page; finance under `/admin/finance` & `/admin/fees` | UX consolidation |
| Teacher | Large `/teacher` surface | Keep |
| Parent/guardian | `/parent` + `/api/parent` | Keep |
| Student | `/student` + Learn separate auth | Child phone ownership design pending |
| Platform operator | `/platform` | Keep |

**Auth modes:**

- Clerk web sessions (email/password and UI support for `phone_code`) — externally dependent on Clerk configuration.
- SMS invitations (Arkesel) with activation token claim — **partial**, gated by `SMS_INVITATION_DISPATCH_ENABLED` (`src/lib/invitations/channel.ts:25-40`).
- Ghana E.164 normalization for SMS (`normalizeGhanaE164`; `src/lib/phone/ghana.ts`).
- `OTPChallenge` model is **email** `set_password`/`reset_password` and appears **unused** outside the model file — not V2 phone OTP.
- Learn mobile uses **username/password** sessions, not Clerk (`/api/learn/mobile/auth/*`).

### 4.3 Communications

- Bidirectional email: Brevo / Resend / Spaceship / IMAP; reply aliases with `routingToken` (`src/lib/email/routing.ts`).
- Shared inbox models: `EmailThread`, `EmailMessage`, dispatch jobs, suppressions, preferences.
- SMS: Arkesel adapter; invitation dispatch feature-flagged off by default.
- WhatsApp: stub/unsupported provider path — partial.
- Communications outbox: `Communication*` models + Inngest function.

### 4.4 Mobile contracts

| Client | In-tree evidence | Missing |
|---|---|---|
| Konect | `/api/konect/v1/admin/*` (19 routes: assess scanner, email inbox, notifications, reports, calendar, documents); parent family APIs under `/api/parent` (70) | Separate Konect mobile UI repo |
| EduSentrix Learn | `/api/learn/mobile/*` (85 routes: explore, quests, leo, tutor, journey, offline, ghanaian-languages, …) + web management | Separate Learn mobile UI repo |
| Docs | `PARENT_MOBILE_API_CONTRACT.md`, `PARENT_DASHBOARD_API_CONTRACT.md` | `MOBILE_API_CONTRACT_CHECKLIST.md` is **stale** vs implemented parent routes |

### 4.5 Background tasks, toasts, notifications, real-time

| Concern | V1 evidence | V2 implication |
|---|---|---|
| Durable jobs | `BackgroundJob` + 19 kinds in `job-kinds.ts`; Task Centre UI | Port concepts to Solid Queue / TASK-01 |
| Toasts | Sonner + `toast-provider` / `useToast`; some direct `sonner` imports | Centralize NTF-01 |
| Notifications | `Notification` model + persona pages | NTF-02 |
| Real-time | **SSE** (`EventSource` via `/api/admin/metrics/stream`, `sse-manager`) for some admin fee/guardian streams; widespread **React Query polling**; LiveKit for meetings | Not full RT-01; redesign with outbox + Action Cable / mobile invalidation |

### 4.6 UI / brand

- Primary violet `#6d28d9` already in `src/app/globals.css:20` (aligns with UX-01 approved direction).
- Custom controls: `premium-select`, `custom-date-picker`, `ghana-phone-input`, loading skeletons.
- Wizards: Launch, lesson notes, reconciliation, imports, schedule — pattern exists but not one reusable system.
- Light/dark theme migration specs present.

### 4.7 Ghana-specific assumptions (non-exhaustive)

Evidence sample (401 files matched broad Ghana/GHS/+233/en-GH search):

| Area | Evidence |
|---|---|
| School types | `SchoolType = "Basic" \| "SHS"` — `School.ts:24` |
| Phone | `lib/phone/ghana.ts`; Arkesel `normalizeGhanaE164`; `ghana-phone-input` |
| Currency | `lib/fees/money.ts` major↔minor `*100`, default `GHS` / `en-GH` |
| Banks | `data/bank_sort_codes.csv` Ghana banks |
| Curriculum | `ghana_nacca` profile; `ghana-basic-subjects.ts`; Learn `ghanaian-languages` APIs |
| Regions | `constants/ghanaRegions.ts`; enroll form |
| SMS provider | Arkesel |
| Payments | Paystack + Ghana banking fields on School |

## 5. Domain clusters for deep extraction (ED2-00B)

Priority order for business-rule extraction (see also domain map):

1. **IAM / invitations / membership** — phone identity, SMS claim atomicity, Clerk coupling.
2. **Finance** — invoices, allocations, credits, Paystack webhooks, reconciliation, payouts.
3. **Email routing** — token binding, tenant scope, inbound providers.
4. **Academics** — grading policies, report cards, promotions.
5. **Timetable** — conflict rules and publish invariants.
6. **Subscriptions / entitlements** — feature keys, fail-closed behaviour.
7. **Attendance / admissions** — session and application rules.
8. **Learn / Konect contracts** — stable API shapes for dual mobile clients.

## 6. Files / areas to inspect deeply in ED2-00B

Non-exhaustive shortlist:

- `src/lib/fees/**`, `src/lib/paystack.ts`, Paystack webhook route
- `src/lib/email/**` (especially `process-inbound-email.ts`, `routing.ts`, dispatch)
- `src/lib/invitations/**`, `src/lib/auth/**`, `src/lib/notifications/arkesel.ts`
- `src/lib/academics/**`, assessment/exam engine models + root academic specs
- `src/lib/timetable/**` + `MASTER_TIMETABLE_REBOOT_SPEC.md`
- `src/lib/subscriptions/**`, `feature-keys.ts`
- `src/lib/background/**` state machine and policies
- `tests/background-engine/**`, `tests/invitations/**`, `tests/assessment-engine*.ts`, `tests/timetable*.ts`, `tests/multi-tenant.identity.test.ts`
- Mobile contracts under `docs/PARENT_*.md` and all `/api/konect`, `/api/learn/mobile`, `/api/parent` handlers

## 7. Traceability outputs

- Feature matrix: `docs/discovery/V1_TO_V2_FEATURE_TRACEABILITY.csv` (92 stable `V1-F-####` rows)
- Domain/dependency map: `docs/discovery/ED2-00A_DOMAIN_AND_DEPENDENCY_MAP.md`
- Risks/gaps: `docs/discovery/ED2-00A_RISK_AND_GAP_REGISTER.md`

## 8. V1 read-only verification

At inventory start, porcelain line count = **63**, list digest `01cea77a…7f2e`.
ED2-00A work wrote **only** into the V2 workspace under `edusentrix-rails/docs/**`. No V1 files were modified by this checkpoint (re-verified at completion report time).
