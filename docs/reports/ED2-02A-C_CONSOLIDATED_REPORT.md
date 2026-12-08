# ED2-02A–C Consolidated Report

**Date:** 2026-12-08  
**Status:** COMPLETE — awaiting owner acceptance  
**Recommendation:** **GO** for ED2-02D–F authorization after owner review  
**Do not begin ED2-02D until accepted.**

---

### 1. Marketing phase closure

ED2-WEB-01/02/03 **CLOSED**. Major marketing development phase **CLOSED**. Accepted marketing website preserved. See `ED2-WEB-03_FINAL_ACCEPTANCE_REPORT.md`.

### 2. Rails / Ruby versions

Verified from application: **Ruby 4.0.10**, **Rails 8.1.4.1**, PostgreSQL via `pg`.

### 3. ED2-02A

Platform config, UUID foundations, health/ready, request IDs, API `/api/v1` ping, production config fail-closed, parameter filters. Gate **passed**.

### 4. ED2-02B

Organisation → School → Campus, country configurations, Current context, scoped queries, DB ancestry constraints. Gate **passed**.

### 5. ED2-02C

Users, memberships, roles, permission overrides, authorization gate, fail-closed entitlements. Gate **passed**.

### 6. New tables / migrations

| Migration | Tables |
|---|---|
| `20261208180000` | `country_configurations` + pgcrypto |
| `20261208180100` | `organisations`, `schools`, `campuses` |
| `20261208180200` | `users`, `memberships`, `role_assignments`, `permission_overrides` |
| `20261208180300` | `solution_entitlements` |

All **up** on development. Marketing enquiries preserved.

### 7. ER diagram

See `docs/specs/ED2_INSTITUTIONAL_TENANCY_SPEC.md` (mermaid).

### 8–11. Hierarchy, constraints, tenant context, isolation

Implemented per institutional tenancy spec. Isolation = explicit FKs/composite FKs/check constraints + `Authorization::Gate` + scoped helpers. **RLS not enabled**.

### 12–16. Identity, memberships, roles, permissions, resolution

Documented in `ED2_IDENTITY_AND_AUTHORIZATION_SPEC.md`. School owner distinct from bursar. Platform operator separate plane. Unknown permissions fail closed.

### 17–19. Security / concurrency tests

Cross-tenant, privilege escalation (sibling school, platform without context, revoked/suspended), sequential + threaded Current isolation — **pass**.

### 20. API foundation

`/api/v1/ping` only. No unauthenticated tenant-data endpoints. Auth placeholder for ED2-03.

### 21. Entitlement boundary

`solution_entitlements` + `Entitlements::Gate` fail-closed for non-core domains.

### 22. Audit / event boundaries

Documented for ED2-02D–F; no competing audit subsystem created. No ad-hoc broadcasts.

### 23. Automated test totals

| Suite | Result |
|---|---|
| ED2-02 foundation tests | 39 runs (hierarchy/membership/authz/catalogue/platform/isolation) — green |
| Marketing controllers | 22 runs / 308 assertions — green |
| Full suite | 112 runs / 539 assertions — **0 failures**; 1 error in sandbox-only Selenium DNS (`SelectGeometryBrowserTest`) |
| Design tokens | OK |

### 24. Security scanning

- **Brakeman:** 1 medium — pre-existing Design Studio dynamic render path  
- **bundler-audit:** `view_component` GHSA-8qw7-6phv-7q6p (upgrade path ≥ 4.14.0). **Not upgraded** in this checkpoint (major jump; needs deliberate review). Reported honestly.

### 25. Marketing regression

Homepage, enquiry persistence without creating org/user, product/solution routes covered by marketing controller tests — pass. Illustrations untouched.

### 26. Dependency changes

**None** added. No auth/SMS/billing gems.

### 27. Files modified (high level)

Migrations; models (`Organisation`, `School`, `Campus`, `User`, `Membership`, …); `Current`; `Authorization::*`; `Entitlements::Gate`; `Tenancy::ScopedQuery`; health/API controllers; middleware; routes; seeds; `.env.example`; tests; specs/reports; master/ledger/roadmap.

### 28. Migration status

Development: all six primary migrations **up**. Test DB prepared separately (`edusentrix_rails_test`).

### 29. Development server

Owner-managed Puma on **:3000** was left running (not terminated).  
**Restart required** to load new middleware/routes/models:

```bash
# from the EduSentrix app directory, after stopping the current process yourself:
DATABASE_URL=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development bin/rails s -p 3000
```

No detached replacement process was started by this checkpoint.

### 30. Known limitations / deferred

- No OTP/SMS/sessions/onboarding (ED2-03)
- No durable audit store (ED2-02F)
- No outbox/Cable/S3/Task Centre (ED2-02D–F)
- No RLS
- Parent/student resource-level ward/class policies later
- Independent learner registration deferred
- O-09 supporting brand items beyond logo still open
- Public legal/privacy launch requirements outstanding
- ED2-01B M1 still open
- Mobile repos not inspected; API contracts not finalized

### 31. Decisions needing owner review

1. Whether to schedule `view_component` major upgrade for GHSA-8qw7-6phv-7q6p  
2. Confirm app-level isolation (no RLS) remains acceptable for ED2-02D–F  
3. Accept ED2-02A–C before authorizing ED2-02D–F

### 32. GO/NO-GO for ED2-02D–F

**GO** — foundation gates passed; marketing preserved; stop here for owner acceptance. **Do not begin ED2-02D without authorization.**
