# ED2 — Hosting and deployment architecture

**Status:** Proposed · Owner direction incorporated during ED2-00C · **Not provisioned**  
**Staging amendment (2026-12-08):** early permanent V2 staging proposed at **https://rails.edusentrix.app** — see `ED2_STAGING_STRATEGY.md` · checkpoint **ED2-DEP-01**  
**Authority links:** ENG-01 · O-10 · D-001 · Localization data-residency readiness  
**References:** System architecture · Rails scaffold assessment · Realtime · Background tasks · Communications · Localization

## 0. Owner direction (REQUIRED product hosting stance)

Appsentrix already operates **Hetzner** servers. EduSentrix V2 **shall be designed for self-hosted deployment** on Appsentrix-controlled Hetzner infrastructure.

**Preferred deployment-management evaluation:** **Coolify + Docker** (containers as the unit of deploy).
Scaffold also ships **Kamal + Docker + Thruster** — treat as an alternate path to evaluate, not an approved final choice.

**V1 isolation:** tryedusentrix.app production must remain untouched (domain, database, infrastructure).

Exact **server capacity, topology, Hetzner product SKUs, regions/locations, Coolify vs Kamal selection, and object-storage vendor** remain **PROPOSED pending validation**. This document does not authorize provisioning, installs, production access, or deployment. **ED2-DEP-01** is the staging provisioning gate.

---

## 1. Design goals

| Goal | Requirement |
|---|---|
| Control | Appsentrix operates compute, network, backups, and secrets on Hetzner |
| Self-host Rails | Web UI + mobile JSON API from the modular monolith |
| Data plane | PostgreSQL (primary + Solid Cache / Queue / Cable DBs as configured) |
| Async | Solid Queue workers independently scalable from web |
| Realtime | Action Cable + Solid Cable; persistent WebSockets |
| Durability | Transactional outbox / domain events; task recovery across restarts |
| Mail | Inbound (Action Mailbox) + outbound (Action Mailer) processing |
| Objects | S3-compatible object storage (not local disk in production) |
| Isolation | Private server networking; env separation |
| Continuity | Encrypted off-server backups, PITR, restore drills, DR |
| Ops | Monitoring, logging, alerts; controlled deploy/rollback |
| Compliance readiness | Country-specific data protection / hosting readiness hooks (no unverified legal claims) |

---

## 2. Coolify + Docker evaluation (preferred approach to validate)

### Why Coolify is a strong candidate

- Fits Appsentrix self-hosted Hetzner posture (PaaS-like UX on own VMs).
- Native Docker Compose / Dockerfile workflows align with Rails 8 container scaffold.
- Environment separation (dev/staging/demo/production projects).
- Health checks, restart policies, reverse proxy / TLS termination patterns.
- Rollouts and rollbacks via image tags.
- Can host companion services (PostgreSQL, MinIO-class S3, monitoring) on private network.

### Risks / validation items (before approval)

| Item | Risk | Validation |
|---|---|---|
| WebSocket stickiness / proxy | Cable drops or sticky-session misconfig | Staging Cable soak + reconnect tests |
| Multi-process roles | Web vs worker scale independence | Separate Coolify services/containers for `web` and `worker` |
| Secrets | Leakage across envs | Per-env secret stores; no shared prod keys in staging |
| DB ownership | Coolify-managed PG vs dedicated Hetzner PG | Prefer dedicated managed/self-managed PG for production PITR |
| Backup story | App backups ≠ DB PITR | Explicit backup jobs + off-server encrypted copies |
| Kamal overlap | Dual tooling confusion | Choose **one** production deploy path after PoC |

### Kamal (scaffold default) — alternate

Dockerfile comments target Kamal. Kamal is Rails-native, image-based, SSH to hosts. **Proposal:** run a short Coolify-vs-Kamal PoC on non-production Hetzner hosts during ED2-02; pick one primary path (**P-HOST-001**). Do not run both in production without clear ownership.

**Docker remains required** regardless of orchestrator.

---

## 3. Logical runtime topology

```
                    Internet
                       │
              [TLS edge / reverse proxy]
                       │
        ┌──────────────┼──────────────┐
        ▼              ▼              ▼
   Rails web      Rails web      (optional
   (Hotwire)      (/api/v1)       dedicated API)
        │              │
        └──────┬───────┘
               │ private network
     ┌─────────┼──────────┬─────────────┐
     ▼         ▼          ▼             ▼
 PostgreSQL  Solid     Object        Mail
 (primary +  Queue     storage       ingress
  cache/     workers   (S3-comp.)    (Mailbox)
  queue/
  cable DBs)
               │
               ▼
        Solid Cable / Action Cable
        (persistent WebSockets)
```

**Roles (containers/processes):**

| Role | Responsibility |
|---|---|
| `web` | Puma: Hotwire + API; Cable endpoint (or split Cable later) |
| `worker` | Solid Queue; outbox publishers; Task Centre execution |
| `postgres` | Primary data + Solid DBs (or split instances at scale) |
| `storage` | S3-compatible (e.g. Hetzner Object Storage / MinIO) |
| `proxy` | TLS, routing, WebSocket upgrade |
| `mail-ingress` | SMTP/HTTP push → Action Mailbox (provider-dependent) |
| `observability` | Logs, metrics, alerts agents |

Independent scaling: increase `web` replicas for HTTP/WS load; increase `worker` replicas for job backlog — without coupling.

---

## 4. Environments

| Environment | Purpose | Data rules |
|---|---|---|
| **development** | Local / shared dev | Synthetic/anonymized; no production secrets |
| **staging** | Integration, deploy rehearsal, restore drills | Synthetic or scrubbed; production-like topology |
| **demo** | Sales/sandbox schools | Fake PII only (ENG-01) |
| **production** | Live tenants | Strict access; audited changes |

Each environment: isolated networks/projects, separate databases, separate object buckets, separate credentials, separate domains. No shared Redis/PG across prod and non-prod.

---

## 5. Data services

### PostgreSQL

- Source of truth for domain data, Solid Cache, Solid Queue, Solid Cable (per scaffold multi-DB pattern).
- Production: automated backups + **point-in-time recovery (PITR)** via continuous WAL archiving to **off-server encrypted** storage.
- Connection pooling (e.g. PgBouncer) proposed at commercial scale.
- Restore tests scheduled (see §8).

### Object storage

- Active Storage → **S3-compatible** API.
- Encryption in transit and at rest; signed URLs; malware scan gate (ED2-02+).
- Bucket-per-environment; lifecycle policies for soft-deleted blobs.

### Cache / queue / cable durability

- Solid Queue persistence enables Task Centre recovery after process restart.
- Domain events via transactional outbox survive worker crashes.
- Solid Cable / Action Cable: sticky sessions or shared cable adapter DB; reconnect + reconcile (Realtime architecture).

---

## 6. Networking and security

- Private Hetzner network between app, DB, storage, workers.
- Public exposure only via proxy (443); DB/storage not public.
- SSH/bastion restricted; Coolify/Kamal control plane locked down.
- Secrets via env/secret manager — never in images or git.
- TLS everywhere external; internal TLS where practical.
- WAF/rate limits at edge (proposed).
- Firewall: allowlist deploy sources; deny default.

---

## 7. Email processing on self-hosted stack

| Direction | Pattern |
|---|---|
| Outbound | Action Mailer → provider SMTP/API adapter (O-05); retries via Solid Queue |
| Inbound | Provider webhook or SMTP relay → Action Mailbox → durable idempotent jobs |
| Isolation | Tenant routing + quarantine (R-08); no cross-env mail credentials |

DNS (SPF/DKIM/DMARC) and provider choice remain OPEN (O-05). Hosting must allow stable egress IPs if providers require allowlisting.

---

## 8. Backups, PITR, restore testing, DR

### Backups (REQUIRED design)

- **Encrypted** backups stored **off the production server** (separate Hetzner location/account or equivalent).
- PostgreSQL: full + WAL for PITR.
- Object storage: versioning / replication policy (proposed).
- Application config/secrets backup under sealed procedures.
- Retention windows OPEN (legal/commercial).

### Restore testing

- Staging restore from production backup **on a schedule** (proposed monthly minimum for production era).
- Evidence: restore runbook + timed RTO/RPO measurements.
- Never mark backup “healthy” from job-success alone.

### Disaster recovery (proposed targets — not approved SLAs)

| Class | Pilot | Commercial | Large-scale |
|---|---|---|---|
| RPO | ≤ 24h | ≤ 1h (PITR) | ≤ 15m |
| RTO | ≤ 24h | ≤ 4h | ≤ 1–2h multi-AZ/replica |

Targets require capacity validation and owner approval before customer commitment.

### DR runbook themes

Region/host loss · DB corruption · ransomware/compromise · bad deploy · object-store loss · Cable/queue backlog storm.

---

## 9. Monitoring, logging, alerts

| Signal | Examples |
|---|---|
| App | Request latency, 5xx, job fail rate, outbox lag, Cable connects |
| Data | PG connections, disk, replication/WAL lag, backup age |
| Host | CPU, memory, disk, network |
| Security | Auth anomalies, privilege changes, failed deploys |

Centralized logs with PII redaction. Alert routes to on-call (OPEN staffing). No real PII in demo logs.

---

## 10. Controlled deployments and rollbacks

1. Build immutable Docker image from CI (tag = git SHA).
2. Deploy to staging → smoke (migrate, health, Cable, enqueue job).
3. Production deploy via Coolify (or Kamal) with maintenance window when migrations require.
4. Migrations: expand/contract discipline; never destructive without backup checkpoint.
5. Rollback: previous image tag; DB forward-fix preferred; documented irreversible migration exceptions.
6. Feature flags / entitlements for risky module exposure.

**No automatic production deploy from this checkpoint.**

---

## 11. Scale profiles (proposed topologies)

*Capacities are illustrative only — pending validation.*

### A. Limited pilot

- 1–2 Hetzner CX/CPX app nodes (or single node + managed PG).
- Single PostgreSQL with local Solid DBs.
- 1 `web` + 1 `worker`.
- Object storage bucket.
- Coolify on management host or same private network.
- Daily encrypted off-server backups; PITR if feasible.
- Suitable for few schools, Timetable- or Finance-only pilots.

### B. Commercial production

- Separate `web` and `worker` pools (≥2 web for zero-downtime).
- Dedicated PostgreSQL with PITR + off-server WAL.
- PgBouncer; S3-compatible storage; staging+demo+prod isolation.
- Observability stack; monthly restore drills.
- Private network; TLS; secrets per env.
- Cable capacity planned for concurrent parent/teacher sessions.

### C. Large-scale operation

- Horizontally scaled web + workers; queue latency SLOs.
- Primary/replica PostgreSQL; consider splitting Solid Queue/Cable DBs to dedicated instances.
- Multi-node Cable strategy (sticky or DB-backed pubsub).
- Object storage replication; warmer DR standby in second location **if** country rules allow.
- Autoscaling policies (proposed); chaos/restore game days.
- Country data-residency splits if legally required (see §12).

---

## 12. Country-specific data protection and hosting readiness

Localization packs track **hosting readiness**, not just UI language:

| Concern | Architecture hook |
|---|---|
| Data residency | Optional region pin / separate deployment cell per jurisdiction |
| Retention/deletion | Backup + soft-delete policies aligned to pack |
| Cross-border transfer | Document when EU/Africa/other constraints apply |
| Child/education data | Heightened access audit; demo anonymization |

**Do not declare** a country legally or commercially “ready” without regulatory evidence (O-04). Hetzner region choice is a **proposal** per market pack.

---

## 13. Alignment with existing Rails scaffold

| Scaffold item | Hosting implication |
|---|---|
| Dockerfile + Thruster | Container deploy ready |
| `.kamal` / `config/deploy.yml` | Kamal alternate path present |
| `solid_*` + multi-DB | Matches self-hosted durable queue/cache/cable |
| Active Storage local | Must switch to S3-compatible for prod |
| No Action Mailbox gem yet | Add before inbound mail on hosted stack |

---

## 14. Open decisions (hosting cluster under O-10)

| ID | Decision | Status |
|---|---|---|
| **P-HOST-001** | Coolify+Docker as primary deploy path vs Kamal+Docker | Pending PoC |
| **P-HOST-002** | Hetzner region(s) for pilot/production | Pending |
| **P-HOST-003** | Managed vs self-hosted PostgreSQL on Hetzner | Pending |
| **P-HOST-004** | S3-compatible product (Hetzner Object Storage vs MinIO vs other) | Pending |
| **P-HOST-005** | Adopt proposed RPO/RTO classes | Pending |
| O-10 | Sizing, telemetry stack, on-call | Pending ED2-02 |

---

## 15. Explicit non-actions (ED2-00C)

- No server provisioning or Hetzner API use.
- No Coolify/Kamal install on Appsentrix hosts by this agent.
- No production/staging deploy.
- No backup job creation on live infra.
- No secrets exposure.

Next implementation gate: **ED2-02** after ED2-00-M acceptance and owner approval of hosting proposals.
