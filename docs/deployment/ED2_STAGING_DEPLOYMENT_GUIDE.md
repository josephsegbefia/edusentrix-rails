# ED2 — Staging deployment guide (ED2-DEP-01A)

**Status:** Prepared · **Not provisioned / not deployed**  
**Staging URL (planned):** https://rails.edusentrix.app  
**V1 production (untouched):** https://tryedusentrix.app  
**Orchestrator:** Coolify + Docker on Appsentrix Hetzner  
**Rails runtime:** `RAILS_ENV=production` + `EDUSENTRIX_DEPLOY_ENV=staging`

This guide is the owner/operator checklist for **ED2-DEP-01B**. Do not treat local acceptance as hosted security proof.

---

## 1. Topology (selected)

### Early staging (selected for ED2-DEP-01B)

| Role | Image / service | Command | Notes |
|---|---|---|---|
| PostgreSQL | Coolify managed Postgres 16 | — | Private network only |
| migrate (one-shot) | App image | `RUN_DB_PREPARE=true bin/rails db:prepare` | Exactly one migrate step before web/worker |
| web | App image | `./bin/thrust ./bin/rails server` | Health `/up`, ready `/ready` |
| worker | App image | `RUN_DB_PREPARE=false bin/jobs` | Solid Queue; never migrate |

**Database mode:** `EDUSENTRIX_SOLID_ON_PRIMARY=true` + single `DATABASE_URL`.

**Why single-DB for early staging**

- Solid Queue / Cache / Cable tables already live on the primary schema.
- Dedicated `db/cache_migrate`, `db/queue_migrate`, `db/cable_migrate` paths are not yet provisioned.
- Single-DB is sufficient for owner hosted acceptance and Cable/worker verification.
- Trade-off: less isolation under load; promote to multi-DB before commercial traffic.

**Durable target (later)**

Unset `EDUSENTRIX_SOLID_ON_PRIMARY` and provision `CACHE_DATABASE_URL`, `QUEUE_DATABASE_URL`, `CABLE_DATABASE_URL` with matching migrate paths.

Repository reference compose: `docker-compose.staging.yml` (local rehearsal ports `13000` / `55433` — isolated from owner `bin/dev` on `:3000` and Postgres `:55432`).

---

## 2. Required environment variables

### Identity & hosts

| Name | Staging value |
|---|---|
| `RAILS_ENV` | `production` |
| `EDUSENTRIX_DEPLOY_ENV` | `staging` |
| `APP_HOST` | `rails.edusentrix.app` |
| `RAILS_ALLOWED_HOSTS` | `rails.edusentrix.app` |
| `ACTION_CABLE_ALLOWED_REQUEST_ORIGINS` | `https://rails.edusentrix.app` |
| `ACTION_CABLE_URL` | `wss://rails.edusentrix.app/cable` |
| `EDUSENTRIX_FORCE_SSL` | `true` |
| `EDUSENTRIX_ASSUME_SSL` | `true` |
| `RAILS_TRUSTED_PROXIES` | Cloudflare/Coolify CIDRs (optional, comma-separated) |

### Secrets (generate new — never reuse V1)

| Name | Notes |
|---|---|
| `SECRET_KEY_BASE` | `bin/rails secret` — staging-only |
| `RAILS_MASTER_KEY` | Only if using credentials; prefer env secrets in Coolify |
| `DATABASE_URL` | Staging Postgres only |

### Platform

| Name | Staging value |
|---|---|
| `EDUSENTRIX_SOLID_ON_PRIMARY` | `true` |
| `EDUSENTRIX_EXTERNAL_DISPATCH` | `false` |
| `COMMUNICATIONS_SMS_ADAPTER` | `recorded` |
| `ACTIVE_STORAGE_SERVICE` | `local` until object storage ready |
| `RUN_DB_PREPARE` | `true` on migrate only; `false` on worker (web defaults auto) |
| `SOLID_QUEUE_IN_PUMA` | unset/false (use independent worker) |
| `DEV_LAB_ENABLED` | unset/false |
| `DESIGN_STUDIO_ENABLED` | unset/false |

### Object storage (after ED2-DEP-01B bucket create)

| Name | Example |
|---|---|
| `ACTIVE_STORAGE_SERVICE` | `amazon` |
| `S3_BUCKET` | `edusentrix-v2-staging-attachments` |
| `S3_REGION` | `fsn1` (or bucket region) |
| `S3_ENDPOINT` | `https://fsn1.your-objectstorage.com` |
| `S3_ACCESS_KEY_ID` / `S3_SECRET_ACCESS_KEY` | Staging credentials only |
| `S3_FORCE_PATH_STYLE` | `true` |

### Arkesel (prepared — do not activate yet)

| Name | Notes |
|---|---|
| `COMMUNICATIONS_SMS_ADAPTER` | `arkesel` only after owner approval |
| `EDUSENTRIX_EXTERNAL_DISPATCH` | `true` only when authorized |
| `ARKESEL_API_KEY` | Header `api-key` — never log |
| `ARKESEL_SENDER_ID` | Approved sender ≤ 11 chars |
| `ARKESEL_SANDBOX` | default `true` |
| `ARKESEL_TEST_RECIPIENT_ALLOWLIST` | Comma-separated E.164 |
| `ARKESEL_MAX_DISPATCHES_PER_HOUR` | default `20` |

Full non-secret catalogue: `.env.example`.

---

## 3. Recommended server resources

| Resource | Early staging recommendation |
|---|---|
| Hetzner CX / CP | **2 vCPU / 4 GB RAM** minimum; 4 vCPU / 8 GB preferred if Coolify + Postgres co-located |
| Disk | **40 GB** SSD minimum (images + Postgres + local storage volume) |
| Postgres | Coolify private Postgres **or** dedicated Hetzner PG; backups enabled |
| Object storage | Separate **attachments** bucket; separate **backup** bucket/volume (never mix) |

V1 production hardware remains untouched.

---

## 4. Hetzner Object Storage (prepare now, create in 01B)

### Bucket policy

- Visibility: **private**
- No public ACLs / unrestricted signed URL exposure of protected institutional files
- Application authorization stays on Rails (`InstitutionalFilesController`; `active_storage.draw_routes = false`)
- Prefer **server-side uploads** (Hetzner does not reliably support Active Storage browser direct-upload / presigned PUT + CORS)

### Configuration

- Endpoint form: `https://<region>.your-objectstorage.com` (e.g. `fsn1`, `hel1`, `us1`)
- Region must match bucket location
- Credentials: staging-only access key with least privilege to the attachments bucket
- CORS: only if a future browser upload path is approved; default is no CORS / server-mediated upload

### Backup & recovery

- Attachments bucket ≠ backup storage
- Nightly encrypted DB dumps off-server + object-storage versioning or separate backup bucket
- Document restore drill during ED2-DEP-01C

---

## 5. SMS / Arkesel readiness

- Boundary: `Communications::SmsGateway`
- Live adapter: `ArkeselAdapter` → `POST https://sms.arkesel.com/api/v2/sms/send`
- Rails owns OTP challenge lifecycle; Arkesel only delivers the body
- Staging default adapter: `recorded` (persists encrypted payload, no network send)
- Recovery / contact-change / privileged step-up remain **fail-closed**
- Do not log OTP values or API keys

---

## 6. GitHub → Coolify workflow

```
feature branch → PR → CI (tests + brakeman + bundler-audit + importmap)
  → merge to master (owner-approved)
  → Coolify webhook / manual deploy of approved SHA
  → hosted acceptance on rails.edusentrix.app
  → later production promotion (separate secrets + infra)
```

CI workflow: `.github/workflows/ci.yml` (tracks `main` and `master`).  
Do not push/merge/change remotes without owner authorization.

---

## 7. Owner setup steps (ED2-DEP-01B)

### A. Server & Coolify

1. Select an **existing or new** Hetzner server distinct from V1 production.
2. Install/update Coolify if needed (do not modify V1 app definitions).
3. Create Coolify **project** `edusentrix-v2-staging`.
4. Create application from GitHub repo `josephsegbefia/edusentrix-rails`, branch `master` (or approved deploy branch).
5. Build with repository `Dockerfile`.
6. Add services:
   - **migrate** one-shot / pre-deploy: `RUN_DB_PREPARE=true bin/rails db:prepare`
   - **web**: `./bin/thrust ./bin/rails server`
   - **worker**: `RUN_DB_PREPARE=false bin/jobs`
7. Attach private PostgreSQL; set `DATABASE_URL` + `EDUSENTRIX_SOLID_ON_PRIMARY=true`.
8. Mount persistent volume at `/rails/storage`.
9. Health checks: `/up` (liveness), `/ready` (readiness). Graceful stop ≥ 30s.

### B. Secrets

Generate staging-only `SECRET_KEY_BASE`. Paste all env vars from §2. Confirm Dev Lab / Design Studio / external dispatch remain off.

### C. DNS & Cloudflare (zone-safe)

1. In the `edusentrix.app` zone only, create **A/AAAA or CNAME** for `rails` → Coolify/server.
2. Proxy through Cloudflare; SSL/TLS mode **Full (strict)**.
3. Do **not** change zone-wide rules that affect other Appsentrix products.
4. Enable **Cloudflare Access** for staging (restrict to owner emails / Appsentrix IdP).
5. Block direct-origin bypass: firewall allowlist Cloudflare IPs only (or Coolify authenticated origin pulls).
6. Ensure WebSocket upgrade is allowed for `/cable`.
7. Confirm `rails.edusentrix.app` does not collide with V1 `tryedusentrix.app`.

### D. Backups

Enable Coolify/Hetzner Postgres backups to a **separate** backup location. Schedule first restore drill in ED2-DEP-01C.

### E. Object storage & SMS

Create private attachments bucket only when ready; then set S3 env vars. Keep Arkesel inactive until explicit owner SMS approval.

---

## 8. Local rehearsal

```bash
docker compose -f docker-compose.staging.yml --project-name edusentrix-staging-rehearsal up -d --build
# verify :13000 /up /ready ; worker logs ; marketing + auth routes
docker compose -f docker-compose.staging.yml --project-name edusentrix-staging-rehearsal down
```

Does **not** use development Postgres `:55432` or stop owner `bin/dev`.

---

## 9. Explicit non-goals (DEP-01A)

- No DNS changes, no Coolify install, no bucket creation, no real SMS, no V1 changes, no ED2-04, no commit/push without authorization.
