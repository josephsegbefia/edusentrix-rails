# ED2-03 — Authentication, school registration and onboarding

**Date:** 2026-12-08  
**Scope:** Coordinated ED2-03A–G checkpoint (first-party phone OTP, sessions, owner registration, guided onboarding, invitations, minimal workspace, Dev Lab persona sessions)  
**ED2-02 status:** Technically complete locally (ED2-02G); owner closure recommended; hosted verification outstanding (ED2-DEP-01C)  
**Recommendation:** **FUNCTIONALLY ACCEPTED by owner (2026-12-08)** · ED2-DEP-01A authorized/completed · hosted visual/security checks retained for DEP-01C  

## Summary

First-party Rails authentication is implemented and locally verified: phone OTP registration/sign-in, revocable sessions, school-owner onboarding, invitation acceptance, minimal authenticated workspace, and Dev Lab persona sessions via the canonical session service. External SMS/email remain disabled. Staging/deployment remain deferred.

## Implemented capabilities

| Area | Status |
|---|---|
| Phone-first OTP (E.164, Ghana-default country packs, HMAC digests, purpose binding, single-use, attempt limits, cooldown, rate limits, replay/concurrency protection) | Done |
| Provider-independent `Communications::SmsGateway` (test + local Dev Lab adapters; provider adapter fail-closed) | Done |
| Revocable `AuthSession` cookies (`edusentrix_session`), fixation rotation, logout/revocation, inactive rejection | Done |
| Action Cable identity via session cookie; suspended/revoked memberships lose institutional Cable identity | Done |
| School owner registration + guided resumable onboarding + transactional idempotent provisioning | Done |
| Invitations (token, expiry, single-use, revoke, recipient/scope/role binding, audited) | Done |
| Minimal workspace (identity, school/org/campus, roles, logout, context switch, invite teammate) | Done |
| Dev Lab persona sessions + OTP/invitation delivery inspection | Done (local/opt-in only) |
| Marketing Sign in / Register school navigation; enquiry flows preserved | Done |

## Proof-of-concept findings

- Existing global `User`, verified contacts, memberships, `Authorization::Gate`, `Current`, outbox/audit, and Cable plug-in points are compatible with first-party auth.
- No external IdP introduced.
- SMS possession alone is **not** treated as sufficient for verified-contact changes or privileged recovery (disabled pending O-02).
- Mobile versioned API auth boundary remains reserved (no unreviewed mobile contracts finalized).

## Registration and onboarding workflow

1. `/register` → personal details + phone  
2. `/verify` → OTP  
3. `/onboarding` steps: school details → country → structure → campus → solution interests → review → welcome  
4. `/workspace` minimal authenticated home  

Existing verified phones are steered to sign-in OTP (no duplicate identity merge on unverified contacts). Solution interests are recorded without creating entitlements/subscriptions.

## Session architecture

- Cookie: `edusentrix_session` (HttpOnly, SameSite=Lax, Secure outside development/test)
- Digested tokens only; raw tokens never logged
- Sliding + absolute expiry; rotate-on-issue; revoke on logout
- Institutional context switch validates membership ownership and active status

## Invitations

- Secure HMAC token digests; 7-day expiry; single-use accept; revoke supported
- Invitable roles restricted (no org-owner / school-owner escalation via invite)
- Accept requires purpose=`invitation_accept` OTP bound to invitation destination
- Simulated SMS only

## Recovery and step-up status

| Capability | Status |
|---|---|
| OTP sign-in for verified phone | Enabled |
| Additional account recovery (SIM-swap resistant, email recovery, recovery codes, KBA) | **Disabled** — needs O-02 |
| Verified contact change | **Disabled** (`Auth::StepUp` fail-closed) |
| Step-up for privileged/financial authority | Framework present; product flows deferred to O-02 decisions |
| Admin overrides / universal recovery codes | Not implemented (intentionally) |

## Migrations

- `20261208220000_create_authentication_foundation.rb` — `otp_challenges`, `auth_sessions`, `invitations`, `onboarding_drafts`, `communication_deliveries`
- `20261208230000_fix_e164_check_constraints.rb` — correct E.164 check regex (`^[+][1-9]…`)

## Security tests and results

| Check | Result |
|---|---|
| Full Rails suite | **194 runs, 887 assertions, 0 failures, 0 errors, 0 skips** |
| Brakeman | **0 warnings** |
| bundler-audit | ViewComponent **3.27.0** GHSA-8qw7 tracked; prior disposition unchanged (3.x backport / upgrade path is 4.x — external deploy needs own security decision) |
| `design_tokens:check` | OK |
| `tailwindcss:build` | OK |
| Browser E2E (ephemeral Selenium) | Registration → onboarding → workspace → invitation accept |
| Real SMS / hosted WebSocket | **Not claimed** |

## Screenshots

Under `docs/reports/screenshots/ed2-03/`:

- `sign_in.png`
- `register.png`
- `recovery.png`
- `home_nav.png`

## Remaining O-02 decisions (exact)

1. Production SMS provider selection and contracts  
2. Email as optional sign-in identifier (if ever)  
3. Account recovery beyond verified-phone OTP (SIM-swap / recycled-number resistant)  
4. Step-up factor for contact changes, privileged role grants, financial authority (passkey vs reviewed factor)  
5. Child / Learn identity model  

## Exact local URLs

| URL | Purpose |
|---|---|
| http://127.0.0.1:3000/sign-in | Sign in |
| http://127.0.0.1:3000/register | School owner registration |
| http://127.0.0.1:3000/verify | OTP verification |
| http://127.0.0.1:3000/onboarding | Guided school onboarding |
| http://127.0.0.1:3000/workspace | Minimal authenticated workspace |
| http://127.0.0.1:3000/institutional_context | Multi-membership switcher |
| http://127.0.0.1:3000/account_recovery | Recovery gate (disabled extras) |
| http://127.0.0.1:3000/invitations/:token | Invitation acceptance |
| http://127.0.0.1:3000/dev-lab/personas | Persona sessions (DEV_LAB_ENABLED + local only) |
| http://127.0.0.1:3000/dev-lab/deliveries | OTP/invitation inspection |

## HOW TO TEST THIS FEATURE

### Restart the owner-managed server (required to load new code/routes)

If the process on port 3000 was started before this checkpoint, restart it in the project root:

```bash
export DATABASE_URL=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development
# stop the existing bin/rails server on :3000 (Ctrl-C in that terminal), then:
bin/rails server -b 127.0.0.1 -p 3000
```

Optional worker (only if exercising queued jobs):

```bash
DATABASE_URL=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development bin/jobs
```

### Register a fictional school end-to-end

1. Open http://127.0.0.1:3000/register  
2. Enter name + Ghana mobile (example national `24 123 4567`)  
3. On `/verify`, open Dev Lab → **OTP / invitations** (requires `DEV_LAB_ENABLED=true`) and copy the inspection code for your destination  
4. Complete onboarding through welcome  
5. Confirm `/workspace` shows school name, role `school_owner`, and logout  

### Invitation (simulated)

1. From workspace → **Invite a teammate**  
2. Read invitation token from Dev Lab deliveries  
3. Open `/invitations/<token>` in a private window, verify OTP, land in workspace as invited role  

### Automated

```bash
RAILS_ENV=test DATABASE_URL=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_test bin/rails test
```

## Deployment prerequisites (not started)

- Owner acceptance of ED2-03  
- O-02 provider/recovery decisions before enabling real SMS or contact-change recovery  
- Then ED2-DEP-01A/B (Hetzner/Coolify/Cloudflare) — **not authorized in this checkpoint**  
- Separate decision on ViewComponent advisory for hosted deploy  

## GO / NO-GO

| Next step | Verdict |
|---|---|
| Owner review / acceptance of ED2-03 | **Ready** |
| Begin ED2-04 | **NO-GO** until ED2-03 accepted |
| Begin ED2-DEP-01A/B/C | **NO-GO** until ED2-03 reviewed and accepted |

**Stop for consolidated owner review.**
