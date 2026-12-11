# ED2-05B–G — Shared Communications Engine Consolidated Report

**Date:** 2026-12-11  
**Prerequisite:** ED2-04H closed (local) · ED2-05A foundation accepted  
**UI:** Owner Modern Violet light UI preserved  
**Recommendation:** **GO for owner review of ED2-05 infrastructure closure (local)**  
**NO-GO:** Live providers · ED2-06 · full Connect product · production release

---

## 1. Existing foundation assessment

ED2-05A provided `Communications::Categories`, `Dispatch`, ledger columns, OTP/invitation wiring, and Connect entitlement boundary for commercial traffic.

**Source audit:** All app SMS call sites use `Communications::Dispatch` (OTP, invitation issue, invitation resend). No competing direct provider call sites remain outside `SmsGateway` adapters.

**Preserved:** OTP sync latency, invitation flows, Recorded/Test/Development/Arkesel adapters, `ExternalDispatch` fail-closed gate, secret stripping, Dev Lab inspection boundary.

---

## 2. Implemented delivery architecture

| Component | Role |
|-----------|------|
| `Communications::Operations` | Server-controlled operation contracts (category/channel/solution/sync) |
| `Communications::Dispatch.submit!` | Canonical entry; derives classification from operation |
| `Communications::Dispatch.sms!` | Backward-compatible helper; rejects category spoofing |
| `Communications::Executor` | Single attempt; OTP expiry / invitation pending revalidation |
| `Communications::DeliverJob` | Solid Queue `communications` for non-sync traffic |
| `Communications::Cancellation` | Cancel only before dispatch (`pending`/`scheduled`/`queued`) |
| `Communications::DeliveryLifecycle` | Valid state transitions |
| `Communications::FailureClassifier` | Temporary / rate-limit / permanent / unknown / expired |

Callers cannot relabel commercial messages as essential. Platform auth OTP may omit school/org.

---

## 3. Provider adapter status

| Channel | Adapter | Live? |
|---------|---------|-------|
| SMS | Test / Development / Recorded / Arkesel / Provider stub | Live only if `EDUSENTRIX_EXTERNAL_DISPATCH=true` + arkesel configured |
| Email | `MailGateway` + `Communications::OutboundMailer` | Recorded only; live blocked (O-05 open) |
| In-app | Bridges to `Notifications::Creator` | Available |
| Push | Not implemented | Shown as planned |
| WhatsApp Business | Not implemented | Shown as planned — no unofficial integration |

Recorded outcomes use status **`simulated`** with metadata `note=recorded_not_external_success`. Never represented as external success.

Credentials never written to metadata, logs, Task Centre, or UI.

---

## 4. Delivery lifecycle

States: `pending`, `scheduled`, `queued`, `processing`, `simulated`, `suppressed`, `cancelled`, `sandbox_accepted`, `accepted`, `delivered`, `failed`, `undeliverable`, `unknown`.

- Provider **acceptance ≠ confirmed delivery**.
- Ambiguous timeouts → `unknown` (no blind resend).
- Expired OTP on retry → `suppressed` (never sends stale codes).
- Bounded retries with exponential backoff via job reschedule.

---

## 5. Template architecture

`Communications::TemplateRegistry` + `TemplateRenderer` + `CommunicationTemplate` model.

- Built-in authentication / institutional / commercial templates.
- Explicit variable allowlist; no code evaluation.
- HTML escaping for email.
- Approved `action_url` host suffixes only.
- Authentication templates not school-editable (`protection`).
- Delivery stores `template_key` + `template_version`; secrets not in history.

---

## 6. Recipient-resolution architecture

`Communications::RecipientResolver` supports `user`, `staff_member`, `guardian`, and platform `destination` (essential only).

Distinguishes contact destination vs verified account vs relationship. Guardian student context retained via active `guardian_relationships`. Revalidation hooks exist for scheduled/retry paths.

Audience builder for Connect is **not** implemented (contract-ready only).

---

## 7. Preferences, consent, suppression

| Model | Purpose |
|-------|---------|
| `CommunicationPreference` | Per org/school/user/destination/channel/category; **cannot** block `platform_essential` |
| `CommunicationSuppression` | Bounce/complaint/manual/invalid destination; active until released |

Consent is **not** inferred from phone/email presence. No school marketing dispatch enabled. No digital parental consent forms (Connect future).

---

## 8. Usage metering

`CommunicationUsageRecord` with measurement classes: estimated / measured / provider_confirmed_usage / provider_confirmed_cost / unknown_cost.

- SMS segmentation estimate is conservative and labeled estimated.
- Idempotency keys prevent double-count on retries/receipts.
- **No prices, credits, wallets, or quotas** (ED2-06).

---

## 9. Webhook and receipt handling

`Communications::ReceiptProcessor` requires `verification_status: verified`.

`Webhooks::CommunicationsController#arkesel` exists but returns **401/unavailable** until `EDUSENTRIX_COMMS_WEBHOOKS=true` **and** provider-documented verification is configured (currently rejected as not configured).

Unauthenticated requests cannot mark delivered/failed.

---

## 10. Management interface

- Route: `/workspace/communications` (+ show)
- Permission: `communications.history.read` (core)
- Nav: Institution section when school context present (Registry-driven)
- Metrics from authorized scoped records only
- Distinguishes recorded vs provider-accepted vs confirmed delivery
- Destinations masked; no OTP/tokens
- Channel readiness table marks push/WhatsApp as planned
- Empty/history screenshots: `docs/acceptance/ED2-05/communications-{desktop,tablet,mobile}.png`

No full Connect dashboard. No fake messages/stats.

---

## 11. Solution entitlement boundaries

| Class | Connect required? |
|-------|-------------------|
| Platform essential (OTP, invites) | No |
| Core / finance transactional | No |
| Commercial optional (`connect.commercial.send`) | Yes — `Entitlements::Gate.enabled?(:connect)` |

Unimplemented solutions cannot send via Connect operate UI (`Solutions::Catalogue.implemented?` still false for connect). Operation contracts prevent forged categories.

---

## 12–14. Security, auth regression, background evidence

| Check | Result |
|-------|--------|
| Cross-tenant scoping via ResourceScope + school filter | Enforced on communications controller |
| Campus membership restricts `campus_id` on deliveries | ResourceScope extended |
| Category spoofing | Rejected in tests |
| Commercial without entitlement | Raises `EntitlementRequired` |
| Unverified receipts | Rejected |
| OTP/invitation/auth registration flows | Green |
| Async institutional job → simulated | Green (`DeliverJob`) |
| Expired OTP suppression | Green |

---

## 15. Full test totals

**450 runs · 4855 assertions · 0 failures · 0 errors · 0 skips**

Brakeman: **0 warnings** (`docs/acceptance/ED2-05/brakeman.txt`)  
Bundler-audit: ViewComponent GHSA-8qw7-6phv-7q6p **TRACKED** (release gate; not resolved)

---

## 16. Browser evidence

| Artifact | Path |
|----------|------|
| Desktop | `docs/acceptance/ED2-05/communications-desktop.png` |
| Tablet | `docs/acceptance/ED2-05/communications-tablet.png` |
| Mobile | `docs/acceptance/ED2-05/communications-mobile.png` |
| Browser test | `test/integration/workspace_communications_browser_test.rb` |

---

## 17. No-fake-data compliance

- No seed of operational communications into owner-managed development DB
- Tests use isolated fixtures only
- Owner Test School academic records untouched
- Dev server not terminated; no commit/push

---

## 18. Remaining provider and product-policy decisions

| Item | Status |
|------|--------|
| O-05 email provider / DNS / inbound | OPEN |
| Live Arkesel activation | Requires explicit authorization + allowlist |
| Arkesel webhook signature material | Not configured — callbacks rejected |
| WhatsApp Business official integration | Future Connect |
| Mobile push | Future |
| Communication prices / quotas | ED2-06 |
| Digital parental consent forms | Connect |
| Full Connect inbox / automation / Leo | Future (see § Connect differentiation) |

### Future Connect differentiation (not implemented)

Intelligent audiences · announcements · institutional inbox · parent acknowledgements · digital consent/permission slips · surveys · scheduled campaigns · no-code automation · official WhatsApp Business · analytics · Leo-assisted messaging with human review · Konect integration.

---

## 19. Manual acceptance instructions

1. With school context, open **Communications** in Institution nav.
2. Confirm channel readiness (SMS/email recorded; push/WhatsApp planned).
3. Confirm empty or recorded history never claims external success rate without provider evidence.
4. Create an invitation; confirm delivery appears as recorded/simulated with masked destination.
5. Confirm OTP sign-in/register still works.
6. Confirm teachers without `communications.history.read` cannot open the page.
7. Do **not** enable live dispatch.

---

## 20. GO / NO-GO

| Decision | Verdict |
|----------|---------|
| ED2-05 shared communications infrastructure (local) | **GO for owner review** |
| Live provider activation | **NO-GO** |
| ED2-06 commercial packaging | **NO-GO** |
| Full EduSentrix Connect | **NO-GO** |
| Production release | **NO-GO** |

---

## Changed surface (high level)

- Migration `20261211010000_ed2_05_communications_engine.rb`
- Services under `app/services/communications/*`
- Models: template, preference, suppression, receipt, usage
- Job: `Communications::DeliverJob`
- Mailer: `Communications::OutboundMailer`
- Workspace communications UI + permissions + nav
- Webhook stub (disabled)
- Specs/roadmap/ledger/capability docs updated
