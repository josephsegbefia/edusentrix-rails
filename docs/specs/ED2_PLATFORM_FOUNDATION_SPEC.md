# ED2 Platform Foundation Specification

**Checkpoint:** ED2-02A–G  
**Status:** Locally verified (ED2-02G) — ED2-02 technical closure recommended; ED2-03 auth plugged in (awaiting acceptance)  
**Stack:** Ruby 4.0.10 · Rails 8.1.4.1 · PostgreSQL

## Environment

| Environment | Database | Notes |
|---|---|---|
| development | `edusentrix_rails_development` | Prefer `DATABASE_URL`; local Docker commonly `:55432` |
| test | `edusentrix_rails_test` | Isolated; never share development/production |
| staging / production | multi-DB primary/cache/queue/cable | Production requires secrets; missing config fails boot |

Non-sensitive examples: `.env.example`. Secrets via Rails credentials / environment — not committed.

## Database conventions

- **Primary keys:** UUID (`pgcrypto` / `gen_random_uuid`)
- **Marketing tables:** retain existing bigint PKs (no rewrite)
- **Foreign keys:** enforced in PostgreSQL; composite FKs for institutional ancestry
- **Timestamps:** `created_at` / `updated_at` (UTC storage; render in institutional TZ later)
- **Lifecycle:** `active | suspended | archived` for institutions/users/country packs
- **Money:** no floating-point financial amounts in this checkpoint
- **Deletion:** `dependent: :restrict_with_exception` for institutional graphs

## Health

| Path | Purpose |
|---|---|
| `GET /up` | Process liveness (Rails health) |
| `GET /ready` | Minimal readiness (`{ status: "ready" }` / `not_ready`) — no secrets, hosts, or tenant data |

## Request context

`Edusentrix::RequestContextMiddleware` sets `Current.request_id` and `X-Request-Id`, then `Current.reset` after each request.

Parameter filtering extended for OTP, session tokens, authorization headers and phone fields.

## API boundary

Reserved: `/api/v1/*`

- `GET /api/v1/ping` — unauthenticated smoke check, no tenant data
- Error envelope: `{ error: { code, message, request_id } }`
- Authentication: first-party sessions (ED2-03)

## Platform services (ED2-02D–F)

| Service | Implementation |
|---|---|
| Transactional outbox | `outbox_events` + `Events::OutboxPublisher` / Claimer / Dispatcher (at-least-once) |
| Realtime | Action Cable channels with server-side auth; minimal envelopes; reconcile via `stream_seq` |
| Background jobs | Solid Queue (local primary tables; production queue DB); Active Job queues `default`/`events`/`tasks` |
| Task tracking | `background_tasks` + `Tasks::Tracker` / `ExecutionContext` |
| Audit | `audit_events` via `Audit::Recorder`; immutable after insert |
| Notifications | Persistent `notifications` (not email/SMS); outbox fan-out |
| Storage | Active Storage local/test; AS public routes off; `InstitutionalFilesController` + download tokens |

ED2-03 plugs production auth into `Cable::Authenticator` and session-backed `Current` (**done locally**).

## Module boundaries (pragmatic)

`app/models`, `app/services/{authorization,entitlements,tenancy,events,cable,audit,notifications,tasks,storage,dev_lab}`, `app/channels`, `app/jobs`, `lib/edusentrix`.

Deferred: ED2-02G observability expansion; production S3 provisioning; business-domain jobs.
