# ED2 — System architecture

**Status:** Proposed · Not self-approved · Aligns D-001–D-010
**References:** Product/solutions, Domain/data, Realtime, Background tasks, Notifications, Mobile API, Rails scaffold assessment, **Hosting and deployment**

## 1. Shape

Modular Rails 8 monolith (`EdusentrixRails`) + PostgreSQL + Solid Queue + Solid Cable + Active Storage, serving:

- Hotwire web (EduSentrix Web)
- Versioned JSON API (`/api/v1`) for Konect and EduSentrix Learn
- Action Mailbox / Mailer adapters for Connect
- Platform Ops as a separate authorization plane

Independently adoptable solutions are **domain packages** inside one deployable app, gated by entitlements — not separate microservices at launch.

## 2. Layering

1. **Delivery** — Controllers, Turbo Streams, API serializers, mailbox ingress.
2. **Application services** — Use-cases with explicit actor + tenant + entitlement checks.
3. **Domain** — Aggregates, invariants (finance, academics, timetable, IAM).
4. **Infrastructure** — DB, jobs, outbox, SMS/email/payment adapters, storage, observability.

Unauthorized paths fail closed. Navigation hiding is not authorization.

## 3. Tenancy

- Tenant key: `organisation_id` / `school_id` (campus optional).
- Every query, job, file, search hit, cable subscription, and export scoped.
- Platform Ops never inherits school roles.

## 4. Cross-cutting platform services (P0)

| Service | Role |
|---|---|
| Identity & sessions | Phone-first OTP; invitations SMS |
| Entitlements | Module activation fail-closed |
| Audit | Privileged + financial + permission changes |
| Domain events + outbox | Reliable publication after commit |
| Task Centre | Durable long-running jobs |
| Notification Centre + toasts | Persistent + ephemeral feedback |
| Localization packs | Country/currency/curriculum/i18n |
| Search / import-export | Scoped indexes and jobs |

## 5. Client sync contract

Authoritative server confirmation before presenting sensitive success. Real-time delivers *authorized* deltas; clients reconcile after reconnect. See Realtime architecture.

## 6. Hosting posture (owner direction)

Self-hosted on **Appsentrix-controlled Hetzner** infrastructure. Preferred deploy-management evaluation: **Coolify + Docker** (Kamal remains scaffold alternate). Runtime must support independently scaled `web` and Solid Queue `worker` roles, PostgreSQL, Solid Cache/Cable, persistent WebSockets, durable outbox/tasks, inbound/outbound email, S3-compatible storage, private networking, env isolation (dev/staging/demo/production), encrypted off-server backups with PostgreSQL PITR and restore drills, monitoring/alerts, controlled rollback, and country hosting-readiness hooks.

Details: `ED2_HOSTING_AND_DEPLOYMENT_ARCHITECTURE.md`. Capacity, topology, regions, and Coolify-vs-Kamal selection are **PROPOSED** (O-10 / P-HOST-*).

## 7. Scaffold alignment

Existing Ruby 4.0.10 / Rails 8.1.4.1 scaffold kept. Gaps (Action Mailbox, ViewComponent, OTP gems, OpenAPI, S3) deferred to ED2-02/03/05 — see `ED2_RAILS_SCAFFOLD_ASSESSMENT.md`. Docker/Kamal files present; production path pending Coolify evaluation.

## 8. Non-goals for ED2-00C

No business implementation, no schema migrations, no provider live traffic, no Design Studio build, **no server provisioning or deployment**.
