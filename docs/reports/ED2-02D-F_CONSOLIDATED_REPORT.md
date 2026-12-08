# ED2-02D–F Consolidated Report — Platform Services and Infrastructure

**Date:** 2026-12-08  
**Checkpoint:** ED2-02D (outbox/realtime) · ED2-02E (jobs/tasks) · ED2-02F (audit/notifications/storage)  
**Recommendation:** **GO** for ED2-02G  
**Not started:** ED2-02G, ED2-03

---

## 1. ED2-02D–F implementation results

| Area | Result |
|---|---|
| Transactional outbox (P-RT-001) | Implemented — same-TX publish; rollback leaves no deliverable rows |
| At-least-once delivery | Claim via `FOR UPDATE SKIP LOCKED`; retry/backoff; dead-letter after max attempts |
| Idempotent consumers | `event_processing_receipts` unique on `(event_id, consumer_key)` |
| Action Cable auth boundary | `Cable::Authenticator` — test identities in test; signed Dev Lab tokens in development; production rejects until ED2-03 |
| Subscription authorization | Live membership reload; cross-tenant reject; reconcile via `stream_seq` |
| Solid Queue | Primary-DB tables for local; production keeps dedicated queue DB |
| Background tasks | Persistent `background_tasks` + demo jobs only |
| Audit | Durable `audit_events`; readonly after create; membership lifecycle audited |
| Notifications | Persistent in-app only; outbox event for delivery fan-out |
| Active Storage | Local/test disk; S3-compatible config prepared (not provisioned); AS public routes disabled; authorized download tokens |

## 2. Security findings and disposition

| Finding | Disposition |
|---|---|
| ViewComponent GHSA-8qw7-6phv-7q6p / 3.27.0 | **Unchanged from ED2-02A–C review — GO.** No major upgrade. Advisory-db over-match tracked. |
| Brakeman Design Studio dynamic render | Previously fixed (allowlist). Re-scan: **0 warnings**. |
| Dev Lab Dev Lab SQL count interpolation | Fixed with allowlisted table map. |
| Dev Lab access | Still: `DEV_LAB_ENABLED=true` + development/test only + `request.local?`. |
| Demo restore | Unchanged — demo_key only; marketing enquiries preserved. |
| Default Active Storage blob routes | **Disabled** (`config.active_storage.draw_routes = false`). Protected files via `InstitutionalFilesController` + short-lived download tokens + live `Storage::AccessGate`. |
| Cable production auth | No unauthenticated production channel. ED2-03 plugs into `Cable::Authenticator`. |

**Remaining release blockers (tracked, not blocking 02G):**

- Production authentication / session (ED2-03)
- Production S3 provisioning, malware scan/quarantine workflow
- Hetzner/Coolify PoC and Solid Cable multi-DB production verification
- Observability expansion (ED2-02G)
- Live browser Cable E2E against owner Puma (verified via ActionCable test adapter + Dev Lab dispatch)

## 3. Database migrations

| Migration | Purpose |
|---|---|
| `20261208190001_create_active_storage_tables` | Active Storage blobs/attachments |
| `20261208200000_create_platform_services_foundation` | outbox_events, background_tasks, audit_events, notifications, institutional_files, event_processing_receipts |
| `20261208201000_create_solid_queue_tables_for_primary` | Solid Queue tables on primary for local workers |

## 4. Event and job architecture

- **Publisher:** `Events::OutboxPublisher` — minimal sanitized payloads; school `stream_seq` under advisory lock
- **Claim/dispatch:** `Events::OutboxClaimer` + `Events::Dispatcher` + `Events::DispatchOutboxJob` (queue `events`)
- **Realtime:** `InstitutionStreamChannel`, `UserNotificationsChannel`; envelopes only; clients re-fetch
- **Sync contract:** `Events::SyncContract` schema v1 (demo/notification/task/audit/file) — Konect/Learn ready, not finalized
- **Jobs:** queues `default` / `events` / `tasks`; context via `Tasks::ExecutionContext` (re-checks membership; does not trust stale request auth)
- **Demo jobs only:** `Tasks::DemoDeterministicJob`, `DemoProgressJob`, `DemoFailureJob`

## 5. Audit and notification architecture

- **Business audit:** `AuditEvent` via `Audit::Recorder` (no secrets; OTP stripped)
- **Integrity:** `readonly?` when persisted — ordinary updates/deletes raise
- **Ops logs:** Rails.logger
- **Rejected attempts:** `outcome: rejected` (ready; used as needed)
- **Notifications:** persistent rows + outbox `platform.notification.created`; not toasts / not email/SMS

## 6. Storage authorization

- Institutional ownership (`organisation_id` / optional `school_id`)
- Permissions `files.read` / `files.upload` (core domain; fail-closed entitlements N/A)
- Size + content-type allowlist; private downloads via signed download token **and** live gate
- Cross-tenant download rejected in tests
- Production S3-compatible stub in `config/storage.yml` — **not provisioned**

## 7. Dev Lab improvements

New sections: Events, Jobs, Tasks, Audit, Notifications, Storage, System health.  
Allowlisted POST demos (1–8) only — no arbitrary job runner.  
URLs (local, opt-in):

- http://127.0.0.1:3000/dev-lab
- http://127.0.0.1:3000/dev-lab/events
- http://127.0.0.1:3000/dev-lab/jobs
- http://127.0.0.1:3000/dev-lab/tasks
- http://127.0.0.1:3000/dev-lab/audit
- http://127.0.0.1:3000/dev-lab/notifications
- http://127.0.0.1:3000/dev-lab/storage
- http://127.0.0.1:3000/dev-lab/diagnostics

## 8. Automated test totals

**Full suite (post-implementation):**  
`156 runs, 718 assertions, 0 failures, 0 errors, 1 skip`

Skip: `SelectGeometryBrowserTest` — live studio on `:3001` not running (pre-existing; unrelated to 02D–F).

**Focused 02D–F coverage includes:** atomic outbox + rollback, concurrent claim, idempotent consumer, retry/dead, unauthorized/cross-tenant Cable, reconcile, job context isolation, task lifecycle, audit integrity, notification isolation, file auth/cross-tenant, Dev Lab denial + allowlisted demo.

**Brakeman:** Security Warnings **0**.

## 9. Actual integration verification

| Check | Method | Result |
|---|---|---|
| PostgreSQL migrations | `bin/rails db:migrate` on `:55432` | Pass |
| Outbox + claim SQL | Automated against local PG | Pass |
| Action Cable auth/streams | `ActionCable::Channel::TestCase` + test adapter | Pass |
| Active Job demo path | `:test` adapter in test; Solid Queue configured for development | Pass |
| Solid Queue worker process | Tables installed; `bin/jobs` in Procfile.dev | Configured — owner starts via `bin/dev` / `bin/jobs` |
| Live browser Cable against Puma :3000 | Not run as full E2E in this checkpoint | **Not claimed** — use Dev Lab demo 8 + ActionCable tests |
| Production multi-DB queue/cable | Not provisioned | Deferred |

## 10. Development startup commands

Owner-managed Puma on `:3000` should be **restarted once** to load Solid Queue adapter + new routes (do not kill without owner).

```bash
# Preferred all-in-one (web + jobs + css)
DEV_LAB_ENABLED=true bin/dev

# Or keep existing web server and add worker only:
bin/jobs

# Demo data (if needed)
bin/rails demo:seed
```

PostgreSQL: existing `DATABASE_URL=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development`

## 11. HOW TO TEST THIS FEATURE

1. Ensure `DEV_LAB_ENABLED=true` on the owner server and restart Rails once.
2. Seed if needed: `bin/rails demo:seed`
3. Open http://127.0.0.1:3000/dev-lab/events — click **Create durable event**; confirm row appears.
4. Open http://127.0.0.1:3000/dev-lab/jobs — **Process background job**; then **Tasks** for progress demo; **simulate failure**.
5. Open Audit / Notifications / Storage demos; confirm real rows (not invented stats).
6. Storage demo returns an authorized local download path — open it while logged context is via token.
7. Negatives: unset `DEV_LAB_ENABLED` → `/dev-lab` 404; non-local host → 403.
8. Marketing home still loads: http://127.0.0.1:3000/

## 12. GO/NO-GO for ED2-02G

**GO** — platform services foundation is in place with automated security-boundary coverage, Brakeman clean, and Dev Lab diagnostics. Proceed to ED2-02G observability when authorized. Do not start ED2-03 until owner accepts this checkpoint if acceptance is required by process.

---

## 13. Staging strategy amendment (2026-12-08) — deployment readiness

**Proposed staging:** https://rails.edusentrix.app (Hetzner / Docker / Coolify / Cloudflare)  
**V1:** tryedusentrix.app untouched  
**Deploy:** **not performed** — awaits **ED2-DEP-01**

### Hardened for hosted compatibility

| Requirement | Status |
|---|---|
| Production-grade container (`Dockerfile` + Thruster) | Ready |
| Independent Solid Queue worker (`bin/jobs`, `Procfile`) | Ready |
| Cable behind reverse proxy (SSL assume/force, allowed origins, `/cable`) | Configured via ENV — **live proxy soak = ED2-DEP-01** |
| Configurable PostgreSQL (`DATABASE_URL`, optional multi-DB) | Ready |
| `EDUSENTRIX_SOLID_ON_PRIMARY=true` early single-DB mode | Ready (cache/queue/cable tables on primary) |
| Persistent storage volume / future S3 ENV | Local volume ready; S3 stub ready — **bucket not provisioned** |
| Secrets via environment | Documented; no secrets committed |
| Safe migrations (`db:prepare` in entrypoint / release) | Ready |
| Coolify readiness (`GET /ready`) | Checks primary (and queue when multi-DB) |
| Dev Lab / Design Studio / auth shortcuts off on staging/production | Enforced |
| External SMS/email dispatch off by default | `EDUSENTRIX_EXTERNAL_DISPATCH` gate |

### Remaining deployment-readiness issues (track into ED2-DEP-01)

1. **No Coolify/Hetzner/Cloudflare resources provisioned yet** — intentional.
2. **WebSocket path through Cloudflare→Coolify** not soak-tested live.
3. **S3-compatible bucket + IAM** not provisioned; early staging would use a persistent Docker volume for Active Storage (acceptable only for non-sensitive demo files).
4. **Multi-DB topology** preferred for durable staging; solid-on-primary is a PoC shortcut.
5. **Separate staging secrets/DB** must be created (never reuse V1 production credentials).
6. **DNS for rails.edusentrix.app** not configured in this checkpoint.
7. **Kamal vs Coolify** final production path still evaluated under P-HOST-001; Coolify preferred for staging PoC.
8. Elaborate Dev Lab dashboards further deferred — foundation retained only.

Detail: `docs/architecture/ED2_STAGING_STRATEGY.md`
