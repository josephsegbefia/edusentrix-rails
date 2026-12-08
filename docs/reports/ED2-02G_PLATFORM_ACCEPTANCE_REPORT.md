# ED2-02G — Platform Acceptance Report

**Date:** 2026-12-08  
**Scope:** Integrated local verification of ED2-02A–F; corrective closure; authentication readiness for ED2-03  
**Recommendation:** **GO for ED2-03** · **Recommend ED2-02 closure** (owner acceptance)  
**Not started:** ED2-03 implementation · ED2-DEP-01A/B/C · any external hosting

---

## 1. Integrated verification results

| Area | Result | Evidence |
|---|---|---|
| Org → School → Campus hierarchy | **Pass** | Model/constraint tests; live FK rejection (`InvalidForeignKey` on orphan campus) |
| DB constraints / lifecycle | **Pass** | Check constraints + composite FKs; institutional hierarchy tests |
| Scoped memberships / global users | **Pass** | Membership authorization + demo seed |
| Country configuration | **Pass** | `CountryConfiguration` via fixture helper / seeds |
| Dev vs test DB isolation | **Pass** | Distinct DB names; test suite uses `edusentrix_rails_test` |
| Marketing enquiries intact | **Pass** | No truncate/reset; enquiry create smoke `0→1`; suite persistence tests |
| Cross-org / sibling-school / campus isolation | **Pass** | Authorization + tenant context tests |
| Privilege escalation / revoked / suspended / inactive | **Pass** | Membership authorization suite |
| Missing context / concurrency isolation | **Pass** | Gate + `Current` thread isolation tests |
| Fail-closed entitlements | **Pass** | `Entitlements::Gate` + auth tests |
| Outbox atomicity / rollback / claim / idempotency / retry | **Pass** | `EventsOutboxTest` + live dispatch smoke (`delivered`) |
| Cable auth / cross-tenant / reconcile | **Pass** | Channel tests (test adapter + controlled identities) |
| Solid Queue enqueue | **Pass** | Development adapter `solid_queue`; job row + ready execution created |
| Task lifecycle / context isolation / cancel auth | **Pass** | Platform services tests + demo job completed |
| Audit durability / immutability | **Pass** | `ReadOnlyRecord` on update; membership lifecycle audits |
| Notification recipient isolation | **Pass** | Live smoke + suite |
| Storage auth / cross-tenant / AS routes off | **Pass** | `draw_routes=false`; upload + cross-tenant deny; controller tests |
| Dev Lab opt-in / staging-prod denial / local-only | **Pass** | Unit/integration tests; Design Studio also staging/prod denied |
| Design tokens / Tailwind | **Pass** | Token tests; `app/assets/builds/tailwind.css` present |
| Marketing site | **Pass** | `GET /` → 200 on owner server; marketing controller tests |

---

## 2. Defects discovered and corrected

| Defect | Disposition |
|---|---|
| `SelectGeometryBrowserTest` skipped (required detached `:3001`) | **Fixed** — ephemeral in-process Capybara server + direct Selenium (avoids CDP SystemTest teardown flake). Now **0 skips**. |
| Design Studio could enable on `staging` env | **Already corrected** in prior amendment — production-like denial verified in ED2-02G |
| Authz spec still said audit/realtime “deferred” | **Doc corrected** to reflect ED2-02D–F delivery |
| Roadmap still implied DEP-01 before ED2-03 | **Updated** — DEP-01A/B/C deferred until after ED2-03 |

No speculative refactors or ViewComponent major upgrade.

---

## 3. Automated test totals

**Full suite (ED2-02G):**  
`159 runs, 743 assertions, 0 failures, 0 errors, 0 skips`

Includes marketing, Design Studio, institutional/authorization, platform services (outbox/Cable/tasks/audit/notifications/storage), Dev Lab, tokens, and the previously skipped select geometry browser test.

---

## 4. Actual infrastructure tests

| Check | Method | Result |
|---|---|---|
| Local PostgreSQL | Live runner against `:55432` development DB | Pass |
| DB FK enforcement | Invalid campus insert | Rejected |
| `/up` / `/ready` on owner `:3000` | HTTP | `200` / `ready` with `checks.primary=ok` |
| Marketing home | HTTP `:3000` | `200` |
| Solid Queue adapter (development) | `perform_later` | Row in `solid_queue_jobs` + `solid_queue_ready_executions` |
| `bin/jobs` / Solid Queue gem | CLI/environment load | Solid Queue **1.7.2** loads |
| Demo job execution | `perform_now` | Task `completed` |
| Outbox dispatch | Live dispatcher | `delivered` |
| Continuous `bin/jobs` supervisor soak | Not left running (avoid detached workers) | **Documented for owner:** run `bin/jobs` or `bin/dev` |

---

## 5. Security scan results

### ViewComponent / GHSA-8qw7-6phv-7q6p

| Item | Finding |
|---|---|
| Installed | **view_component 3.27.0** |
| Advisory | **GHSA-8qw7-6phv-7q6p** (incomplete fix follow-on to CVE-2026-54497) |
| Affected functionality | Reused component instance leaking `with_content` / slot state across renders |
| Official 4.x patch | `>= 4.14.0` |
| 3.x status | CVE-2026-54497 marks `< 4.0.0` unaffected; **3.27.0** carries the 3.x backport for GHSA-8qw7 |
| bundler-audit | Still flags 3.27.0 because advisory-db lists only `patched_versions: ">= 4.14.0"` (**over-match**) |
| EduSentrix applicability | **Low** — components constructed per render (`Ui::*Component.new`); no memoized/reused instances found |
| Mitigation | Remain on 3.27.0; no uncontrolled major upgrade |
| Remaining remediation | Track advisory-db accuracy; deliberate 4.x evaluation later if desired |
| External deploy | Local GO **≠** automatic approval for hosted deployment |

### Scanners

| Scanner | Result |
|---|---|
| Brakeman | **Security Warnings: 0** / Errors: 0 |
| bundler-audit | Flags ViewComponent GHSA-8qw7 only (disposition above) |

---

## 6. Unexecuted or deferred checks

| Item | Why deferred |
|---|---|
| Live browser WebSocket E2E with production sessions | Requires **ED2-03** auth; then **ED2-DEP-01C** hosted Cable soak |
| Long-running Solid Queue supervisor under load | Owner starts `bin/jobs` / `bin/dev`; not left as detached agent process |
| Production/staging S3 security & restore drills | Hosted verification **ED2-DEP-01C** |
| Hetzner / Coolify / Cloudflare | **ED2-DEP-01A/B after ED2-03** — not provisioned |
| Persona session switching in Dev Lab | Explicitly ED2-03 |

---

## 7. Authentication readiness (ED2-03 — not implemented)

Platform can support the approved auth/onboarding design without reopening settled architecture:

| Capability | Foundation ready? | Notes |
|---|---|---|
| Phone OTP authentication | **Ready to build on** | `User.primary_phone_e164` + verified timestamps; OTP challenge models/sessions **not built** |
| Email-based authentication | **Partial** | Email optional contact exists; approved UX is phone-first — email as sign-in remains a product/provider decision (O-02) |
| Verified contact identities | **Ready** | Verified-at columns; unverified never treated as verified |
| Secure revocable sessions | **Boundary ready** | `Current` + Cable authenticator plug-in point; session store/revocation **ED2-03** |
| SMS invitations | **Ready to build on** | Membership `invited` status; dispatch gated off (`EDUSENTRIX_EXTERNAL_DISPATCH`) |
| Account recovery / step-up | **Spec ready** | Implementation + provider OPEN (O-02) |
| School owner registration / guided onboarding | **Ready to build on** | Org/school/campus + `school_owner` role catalogue |
| Membership + role assignment | **Implemented** | Gate consumes memberships/roles/overrides/entitlements |
| Future mobile authentication | **Contract-ready** | Sync contract / Cable boundary; mobile repos still gated (O-08) |

### Unresolved decisions (do not reopen unnecessarily)

- **O-02:** exact OTP/SMS providers, passkeys/step-up, recovery, child Learn identity  
- **O-05 / O-06:** email/payment providers (later phases)  
- Email-as-login vs phone-only for school personas (approved direction remains phone-first)

---

## 8. Remaining release blockers

| Blocker | Gate |
|---|---|
| No production authentication/sessions | **ED2-03** |
| No hosted staging environment | **ED2-DEP-01A/B after ED2-03** |
| Hosted Cable/worker/storage verification | **ED2-DEP-01C** |
| External SMS/email not authorized | Keep dispatch disabled until configured |
| ViewComponent 4.x evaluation (optional) | Non-blocking for ED2-03 |
| ED2-01B owner visual acceptance (M1) | Separate design acceptance track |

---

## 9. GO/NO-GO

| Decision | Recommendation |
|---|---|
| **ED2-02 local platform closure** | **GO** — mandatory local gates passed |
| **Begin ED2-03** | **GO** |
| **Begin ED2-DEP-01A/B / external hosting** | **NO-GO** until after ED2-03 (owner sequence) |
| **Claim hosted verification** | **NO** — tracked as ED2-DEP-01C only |

---

## 10. Owner notes

- Owner-managed server on `:3000` was not terminated.
- Demo data was re-seeded for smoke checks (no database truncate).
- Prefer `DEV_LAB_ENABLED=true bin/dev` (web + `bin/jobs` + CSS) when exercising jobs locally.
- Staging domain remains **https://rails.edusentrix.app**; V1 **tryedusentrix.app** untouched.
