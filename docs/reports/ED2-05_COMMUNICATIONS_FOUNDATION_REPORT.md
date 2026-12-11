# ED2-05 — Communications foundation checkpoint

**Date:** 2026-12-10  
**Prerequisite:** ED2-04H formal Core closure — **GO for local development**  
**Stop line:** No live SMS/email/push · no ED2-06 · no unapproved pricing/quotas · no Connect product UI

---

## 1. Existing architecture inspected (reused)

| Capability | Location | Disposition |
|------------|----------|-------------|
| SMS façade + adapters | `Communications::SmsGateway` (Test / Development / Recorded / Arkesel / Provider) | **Retained** |
| Delivery ledger | `CommunicationDelivery` | **Extended** |
| Secure OTP/token inspection | `Communications::SecurePayload` | **Retained** (local/dev adapters only) |
| External dispatch gate | `Edusentrix::ExternalDispatch` | **Retained** (default OFF) |
| OTP issue/verify | `Auth::OtpIssuer` / `OtpVerifier` | Wired through new Dispatch |
| Invitations SMS | `Invitations::Issuer` + workspace resend | Wired through new Dispatch |
| Action Mailer | `ApplicationMailer` scaffold only | **Not expanded** this slice |
| Action Mailbox | Not present | Deferred (O-05) |
| In-app notifications | `Notifications::Creator` + outbox + Cable | **Unchanged** (separate from SMS) |
| Solid Queue / outbox | Events/tasks only — **not** SMS queue yet | Documented for later async slice |
| Entitlements | `Entitlements::Gate` | Used to block commercial category |
| Task Centre | Unrelated to SMS today | Unchanged |

---

## 2. Foundation slices implemented

### Slice A — Shared category model

`Communications::Categories`

- `platform_essential` — OTP, account invitations (never Connect-gated; MOD-05)
- `transactional_institutional` — future school operational messaging
- `commercial_optional` — future Connect / paid messaging (entitlement-gated)

### Slice B — Dispatch façade

`Communications::Dispatch.sms!`

- Classifies every outbound SMS
- Stamps organisation / school / source / correlation / idempotency
- Fail-closed for commercial messages without Connect entitlement
- Delegates delivery to existing `SmsGateway` adapters (no rebuild)

### Slice C — Ledger hardening

Migration `20261210220000_expand_communication_deliveries_for_ed205`

Adds: `organisation_id`, `school_id`, `category`, `source_type`, `source_id`, `correlation_id`, `idempotency_key` (unique when present).

`Communications::LedgerAttributes` strips secrets before metadata persist.

### Slice D — Core call-site alignment

- `Auth::OtpIssuer` → `Dispatch` with `platform_essential` + idempotent issue key  
- `Invitations::Issuer` → `Dispatch` with org/school + invitation URL in SMS body (token not logged in metadata)  
- Invitation **resend** → `Dispatch` reminder without reconstructing raw token  

OTP plaintext remains: hashed in `OtpChallenge`; encrypted in `secure_payload` for local adapters only; filtered from Rails params/logs; **never** in Arkesel metadata.

### Slice E — Documentation

- This report  
- Spec status bump in `ED2_COMMUNICATIONS_SPEC.md`

---

## 3. Explicitly not implemented (deferred)

| Item | Why |
|------|-----|
| Live Arkesel / email / push activation | Requires explicit owner authorization |
| Action Mailbox inbound + shared inbox UI | Later COM slices; O-05 still OPEN |
| Async `DeliverJob` / SMS outbox | Foundation sync path preserved for OTP testability |
| Preferences / consent / opt-out tables | Later |
| Usage metering & commercial quotas | ED2-06 |
| Message templates registry UI | Later |
| Delivery webhooks / DLR | Later |
| Full EduSentrix Connect solution | Not prematurely |

---

## 4. Verification

| Suite | Result |
|-------|--------|
| `test/services/communications/` + OTP flow + invitations | **19 runs, 63 assertions, 0 failures** |
| Invitation acceptance + auth registration + attachment security | **10 runs, 63 assertions, 0 failures** |
| Live provider send | **Not executed** (correctly blocked) |

---

## 5. Architecture distinctions enforced

| Class | Examples | Connect required? |
|-------|----------|-------------------|
| Essential platform | OTP, invitations | **No** |
| Transactional institutional | Future school notices | No (Core / school ops) |
| Optional commercial | Future Connect broadcasts | **Yes** (`Entitlements::Gate.enabled?(:connect)`) |

Provider costs, subscription allowances, and prices remain **unapproved** (ED2-06 / O-07).

---

## 6. Next authorized ED2-05 slices (suggested)

1. Async delivery job for non-OTP traffic (keep OTP sync or inline jobs in test)  
2. Action Mailer outbound behind ExternalDispatch + recorded adapter  
3. Action Mailbox scaffold + quarantine path (COM-03) once O-05 advances  
4. Preference / suppression model  
5. Provider webhook receiver (authenticated)

Stop before live activation and ED2-06.
