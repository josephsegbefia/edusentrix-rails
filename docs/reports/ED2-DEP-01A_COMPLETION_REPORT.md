# ED2-DEP-01A — Staging deployment preparation

**Date:** 2026-12-08  
**Scope:** Deployment preparation only (no provision / DNS / deploy / real SMS / ED2-04)  
**Staging host (planned):** https://rails.edusentrix.app  
**V1 (untouched):** https://tryedusentrix.app  

## Verdict

**GO for ED2-DEP-01B** (owner-led Coolify / Cloudflare / Hetzner configuration together).  
**Conditional** on accepting the ViewComponent advisory disposition below before public exposure beyond Cloudflare Access.

---

## Owner acceptance recorded

| Area | Status |
|---|---|
| ED2-03 manual authentication / onboarding / invitation / institutional context | **Accepted** (owner authorized DEP-01A) |
| ED2-03 outstanding visual / security hosted checks | **Retained** for hosted verification (DEP-01C) |
| ED2-02 local closure | **Recommended CLOSED** (02A–G verified; hosted = DEP-01C) |

Owner is **not** required to repeat previously passed local ED2-03 manual tests.

### Final ED2-03 correction status

| Item | Status |
|---|---|
| Solution selection card spacing / responsive layout | **Done** (H1-03) |
| Create school workspace button states | **Done** (H1-04) |
| ~390px mobile responsiveness | **Done** (H1 pack) |
| Save & exit / onboarding resume | **Done** (wizard resume tests) |
| Local simulated OTP inspection | **Done** (H1-H2; Dev Lab only) |
| Accessible keyboard navigation | **Done** (H1-04 + component tests) |
| Illustrations / existing school records | **Preserved** |

---

## Deployment foundation reused

Existing ED2-02 hardening retained: `Dockerfile`, `bin/docker-entrypoint`, root `Procfile`, `Edusentrix::Runtime`, production SSL/host/Cable helpers, `/up` + `/ready`, Solid Queue worker role, Active Storage private routes off, Dev Lab / Design Studio production-like denial.

**New / updated in DEP-01A**

- `docker-compose.staging.yml` — isolated rehearsal topology
- `EDUSENTRIX_DEPLOY_ENV` staging identity + no-index headers
- `Communications::SmsGateway::RecordedAdapter` + `ArkeselAdapter` (inactive)
- `aws-sdk-s3` (require false) for future Hetzner S3
- `.env.example`, CI branches `main`+`master`
- `docs/deployment/ED2_STAGING_DEPLOYMENT_GUIDE.md`

---

## Database topology

**Selected for early staging:** single Postgres + `EDUSENTRIX_SOLID_ON_PRIMARY=true`.

**Trade-off:** simpler Coolify start; Solid tables share primary. Multi-DB remains the durable production target once dedicated migrate paths exist.

**Migration control:** one-shot migrate service with `RUN_DB_PREPARE=true`; workers force `false`. No automatic seed / destructive restore.

---

## Repository / branch status

| Item | Value |
|---|---|
| Remote | `origin` → `git@github.com:josephsegbefia/edusentrix-rails.git` |
| Branch | `master` (tracks `origin/master`) |
| Push / commit | **Not performed** (owner authorization required) |
| Working tree | Dirty — ED2-03 H1 + DEP-01A prep changes uncommitted |

---

## Security findings

| Check | Result |
|---|---|
| Rails suite | **221 runs, 1004 assertions, 0 failures, 0 errors, 2 skips** |
| Brakeman | **0 warnings** |
| bundler-audit | **GHSA-8qw7** on `view_component 3.27.0` only |
| design_tokens:check | OK |
| assets:precompile | OK |
| Dev Lab / Design Studio on production-like | Denied |
| Staging no-index | `EDUSENTRIX_DEPLOY_ENV=staging` → `X-Robots-Tag: noindex, nofollow` |
| External SMS | Off (`EDUSENTRIX_EXTERNAL_DISPATCH` unset/false) |
| Session cookie | `edusentrix_session` HttpOnly, SameSite=Lax, Secure outside dev/test, host-scoped |
| Active Storage public blob routes | Disabled |
| Invitation / OTP parameter filtering | Present |

### ViewComponent GHSA-8qw7 disposition (reassessed)

- Installed: **3.27.0** (3.x backport release for GHSA-8qw7; commit history includes backport).
- Official advisory patched list still shows only `>= 4.14.0` → bundler-audit over-match.
- App constructs `Ui::*` per render; no memoized cross-request component reuse found.
- Preview / system-test advisories addressed by ≥3.25; EduSentrix does not expose VC preview routes.
- **Risk decision:** remain on 3.27.0 for staging behind Cloudflare Access; schedule deliberate 4.x evaluation separately. **Do not treat advisory silence as proved until advisory DB recognizes 3.x or 4.x is adopted.**

---

## Arkesel readiness

Prepared against official V2 API (`POST https://sms.arkesel.com/api/v2/sms/send`, `api-key` header, sender + recipients + sandbox).  
Adapter includes timeouts, limited retries, allowlist, hourly cap, idempotency guard, metadata sanitization.  
**Not activated.** Default staging adapter: `recorded`.

---

## Container rehearsal

| Check | Result |
|---|---|
| Compose file | `docker-compose.staging.yml` (ports **13000** / **55433**) |
| Owner `bin/dev` / DB `:55432` | **Not disturbed** |
| Image build | **Pass** (`edusentrix-staging-rehearsal-web`) |
| `db:prepare` migrate | **Pass** (isolated Postgres volume) |
| `/up` + `/ready` | **Pass** (`ready` → primary ok) |
| Worker Solid Queue | **Pass** (supervisor/dispatcher/worker/scheduler started) |
| Marketing `/` | **Pass** + `X-Robots-Tag: noindex, nofollow` |
| Auth `/sign-in`, `/register` | **Pass** (200) |
| `/dev-lab`, `/design-studio` | **404** (denied) |
| SMS adapter in container | `recorded` |
| Outbox load / full job processing | Not exercised with synthetic jobs in this prep (worker process healthy) |

Rehearsal stack left running on isolated ports for optional owner inspection; tear down with  
`docker compose -f docker-compose.staging.yml --project-name edusentrix-staging-rehearsal down`.

---

## Remaining blockers for hosted go-live

1. Owner provisions Coolify project + staging Postgres + secrets (01B).
2. DNS `rails.edusentrix.app` + Full (strict) TLS + Access + origin lock-down.
3. Optional Hetzner private attachments bucket (not required for first boot with local volume).
4. Hosted acceptance + Cable/worker/storage verification (**ED2-DEP-01C**).
5. Real SMS remains blocked pending O-02 / owner Arkesel approval.

---

## GO / NO-GO

| Gate | Recommendation |
|---|---|
| ED2-DEP-01B (configure infra together) | **GO** |
| ED2-DEP-01C (claim hosted verified) | **NO-GO** until staging is live and verified |
| ED2-04 | **NO-GO** — not started |
| Real SMS | **NO-GO** |
