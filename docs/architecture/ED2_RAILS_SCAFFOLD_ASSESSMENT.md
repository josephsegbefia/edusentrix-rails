# ED2 — Rails scaffold assessment (read-only)

**Date:** 2026-12-08  
**Scope:** Inspect existing V2 workspace scaffold only. **No modifications** by this checkpoint.  
**App module:** `EdusentrixRails`

## Observed stack

| Item | Value | Notes |
|---|---|---|
| Ruby | `4.0.10` (`.ruby-version`) | Matches modern Rails 8 line |
| Rails | `8.1.4.1` (`~> 8.1.4`) | Aligns with master PROPOSED Rails 8 series |
| DB | PostgreSQL (`pg`) | `edusentrix_rails_{development,test,production}` |
| Assets | Propshaft + Tailwind CSS 4 (`tailwindcss-rails`) + importmap | Aligns with Hotwire/Tailwind proposal |
| Hotwire | `turbo-rails`, `stimulus-rails` | Present |
| Cache / Queue / Cable | `solid_cache`, `solid_queue`, `solid_cable` | Production multi-DB: primary/cache/queue/cable |
| Jobs (dev cable) | `cable.yml` async in development; solid_cable in production | |
| Storage | Active Storage local disk (`tmp/storage`, `storage`) | S3-compatible adapter not yet configured |
| Deploy | Kamal + Docker + Thruster in scaffold; **Coolify+Docker preferred for evaluation** on Hetzner | Present; not validated; see hosting architecture |
| JSON | `jbuilder` | OpenAPI/contract gem not present |
| Auth | No Devise/OTP/passkey gems yet; `bcrypt` commented | Identity PoC is ED2-03 |
| Components | No ViewComponent gem yet | Proposed in master; gap for ED2-01/02 |
| Mail | Default Action Mailer only; Action Mailbox not evident in Gemfile | Gap for ED2-05 |
| Tests | Minitest + Capybara + Selenium; Brakeman; bundler-audit | RSpec not present (acceptable) |
| Custom app code | Scaffold only (~5 Ruby app files: Application* stubs, hello Stimulus) | No business domains |
| Git | No commits yet; entire tree untracked including `docs/` and scaffold | |

## Credentials

`config/credentials.yml.enc` and `config/master.key` exist. **Contents not opened or printed.**

## Alignment with proposed V2 architecture

| Proposed capability | Scaffold fit | Gap for ED2-02+ |
|---|---|---|
| Modular monolith Rails 8 + PostgreSQL | Strong | Domain packaging / Zeitwerk boundaries |
| Hotwire + Tailwind | Strong | Design tokens, ViewComponent |
| Solid Queue Task Centre | Strong base | User-facing Task records + policies |
| Solid Cable realtime | Strong base | Outbox, tenancy-scoped streams |
| Active Storage | Base only | S3-compatible, malware scan, signed URLs |
| Action Mailbox inbound email | Missing | Add for COM-01/03 |
| Phone OTP / SMS adapters | Missing | ED2-03 PoC |
| API `/api/v1` + OpenAPI | Missing | jbuilder only |
| Multi-DB queue/cable | Present in production config | Local/dev parity & ops runbooks |
| Observability | Minimal | APM, audit, job metrics |
| Self-hosted Hetzner | Compatible (containerized) | Coolify vs Kamal PoC; S3-compatible storage; PITR backups |

## Restrictions observed

This assessment did **not** install gems, run migrations, start `bin/dev`, or modify files. A separate local `bin/dev` / `db:prepare` session may be active in the owner environment; that is outside ED2-00C documentation work.

## Recommendation

**Keep** the existing scaffold as the ED2-02 foundation. Do not regenerate. Address gaps (ViewComponent, Action Mailbox, auth, API contracts, multi-tenant middleware, S3 storage, hosting runbooks) in ED2-02/03/05 without rewriting the app shell. Do not treat Kamal as final merely because it is scaffolded.
