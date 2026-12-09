# ED2 — Staging strategy (proposed)

**Status:** ED2-DEP-01A prepared · **Not provisioned** · **ED2-DEP-01B authorized next**  
**Staging URL:** https://rails.edusentrix.app  
**Hard constraint:** EduSentrix V1 at tryedusentrix.app (domain, DB, infra) remains untouched.  
**Operator guide:** `docs/deployment/ED2_STAGING_DEPLOYMENT_GUIDE.md`

## Intent

Stand up a permanent V2 staging deployment on **Hetzner + Docker + Coolify + Cloudflare** so owner acceptance can primarily happen on a hosted, production-like environment, supplemented by local automated and browser tests.

## Sequence (owner-revised 2026-12-08)

1. Complete ED2-02 local platform closure (**ED2-02G**).
2. Implement **ED2-03** authentication and school onboarding.
3. Then authorize **ED2-DEP-01A/B** (Hetzner / Coolify / Cloudflare / DNS).
4. Run **ED2-DEP-01C** hosted integration verification (Cable, workers, storage, TLS).

Do **not** provision external hosting during ED2-02 or as a prerequisite to ED2-03.

## Priorities (amended during ED2-02D–F / ED2-02G)

1. Platform services remain container-ready (outbox, Solid Queue workers, Cable, storage, secrets, migrations, readiness).
2. Keep Dev Lab foundation, fictional seeds, deterministic scenarios and provider simulations.
3. **Defer** elaborate Dev Lab diagnostic dashboards and nonessential simulation UIs.
4. Do **not** deploy or provision until **ED2-DEP-01A/B** is authorized **after ED2-03**.

## Coolify process roles

| Role | Command | Notes |
|---|---|---|
| release / migrate | `RUN_DB_PREPARE=true bin/rails db:prepare` | Safe migrate before web/worker |
| web | `./bin/thrust ./bin/rails server` | Health: `/up`, Ready: `/ready` |
| worker | `RUN_DB_PREPARE=false bin/jobs` | Solid Queue independent of web |

See root `Procfile`.

## Early staging database modes

| Mode | Env | Use |
|---|---|---|
| Single Postgres (PoC) | `EDUSENTRIX_SOLID_ON_PRIMARY=true` + `DATABASE_URL` | Solid Queue/Cache/Cable tables on primary |
| Multi-DB (preferred durable) | unset solid-on-primary; `DATABASE_URL` + `CACHE_DATABASE_URL` + `QUEUE_DATABASE_URL` + `CABLE_DATABASE_URL` | Matches production topology |

Staging credentials and data must be entirely separate from V1 production and from any future V2 production.

## Required secrets / env (non-exhaustive)

```bash
RAILS_ENV=production
APP_HOST=rails.edusentrix.app
RAILS_ALLOWED_HOSTS=rails.edusentrix.app
SECRET_KEY_BASE=...
RAILS_MASTER_KEY=...   # or credentials strategy chosen in ED2-DEP-01
DATABASE_URL=postgres://...
EDUSENTRIX_SOLID_ON_PRIMARY=true   # early PoC only
EDUSENTRIX_FORCE_SSL=true
EDUSENTRIX_ASSUME_SSL=true
ACTION_CABLE_ALLOWED_REQUEST_ORIGINS=https://rails.edusentrix.app
# Optional later:
# ACTIVE_STORAGE_SERVICE=amazon
# S3_BUCKET=... S3_ENDPOINT=... S3_ACCESS_KEY_ID=... S3_SECRET_ACCESS_KEY=...
# EDUSENTRIX_EXTERNAL_DISPATCH=true  # only when SMS/email authorized
```

**Defaults:** external SMS/email/payment dispatch **off** (`EDUSENTRIX_EXTERNAL_DISPATCH` unset/false).  
**Always off on staging/production:** Dev Lab, Design Studio, Cable test identities, Dev Cable tokens.

## Cloudflare / reverse proxy

- TLS terminated at Cloudflare/Coolify; Rails `assume_ssl` + `force_ssl` enabled via runtime helpers.
- WebSocket upgrade must be allowed for Action Cable (`/cable`).
- `/up` and `/ready` excluded from SSL redirect and host authorization blocks for probes.

## Acceptance shift

Future owner acceptance of platform work primarily on **https://rails.edusentrix.app**, with local CI/browser tests remaining required evidence. Local Dev Lab remains a developer aid, not the primary acceptance surface.

## Explicit non-goals for this amendment

- No Coolify install, no Hetzner provisioning, no DNS cutover, no V1 changes.
- No production object-storage claim until buckets and IAM are configured in ED2-DEP-01.
