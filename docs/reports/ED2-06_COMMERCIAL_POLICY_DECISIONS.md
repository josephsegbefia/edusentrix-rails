# ED2-06 — Commercial policy decision register

**Updated:** 2026-12-11 (ED2-06J — initial working commercial policies accepted)  
**Rule:** Agents must not silently resolve OPEN activation items. Working policy ≠ published offer ≠ live billing.

## Policy classes

| Class | Meaning |
|-------|---------|
| **WORKING** | Owner-accepted initial working policy; encode as configurable infrastructure; **do not publish/activate** without further authorization |
| **APPROVED principles** | Architectural invariants safe to enforce |
| **OPEN activation** | Required before live/publication behaviour |

## ED2-05 / ED2-06A–I acceptance

| Item | Disposition |
|------|-------------|
| ED2-05 communications | **ACCEPTED (local)** — 450/4855; Brakeman 0; no live providers claimed |
| ED2-06A–I commercial foundation | **ACCEPTED as local foundation** — 470/4936; Brakeman 0; no fabricated commercial records |
| Final price publication | **Unauthorized** |
| Live payments / production billing | **Unauthorized** |

## APPROVED principles

- Free Core remains permanently free and independently useful.
- Solutions are independently adoptable.
- Subscription ≠ entitlement ≠ authorization ≠ implementation.
- Payment confirmation, subscription state, and entitlement state are separate.
- No client-supplied prices or payment statuses trusted.
- Exact decimal / integer minor-unit money only.
- Historical invoices immutable except auditable corrections.
- Price changes do not silently alter existing agreements.
- SaaS billing (Appsentrix↔institution) is separate from school Finance (ED2-08).
- Konect is a delivery surface, not a commercial SKU.
- Subscription expiry does not automatically delete institutional records.
- Core remains accessible after paid subscription expiry.

## WORKING — Free Core

Preserve without commercial subscription:

- Institutional profiles, campuses, students, guardians, staff
- Academic structure, classes, subjects, enrolments, basic placement
- Teaching assignments, team/permissions, authorized import/export
- Essential communications, security and privacy

**Proposed initial allowances (configurable; not activated as hard limits):**

| Dimension | Working proposal |
|-----------|------------------|
| Schools | 1 |
| Campuses | 1 |
| Management accounts | 5 |
| File storage | 1 GB |
| Basic people records | Unlimited subject to explicit fair-use policy |

Do **not** retroactively restrict existing institutions.  
Do **not** activate hard enforcement until measurement, expansion paths, and exceeded-allowance behaviour are defined.  
Unlimited must remain an explicit policy value, not a sentinel integer.

## WORKING — Ghana price book (unpublished)

Termly list prices for ≤200 students (GHS):

| Solution | Termly |
|----------|-------:|
| Timetable | 200 |
| Finance | 350 |
| Academics | 300 |
| Connect | 150 |
| Admissions | 150 |
| Attendance | 150 |
| Teaching | 180 |
| Workforce | 150 |
| Library | 100 |
| Commerce | 150 |
| Intelligence | 250 |

Learn: **GHS 3 / subscribed learner / month**.

Size multipliers: ≤200 ×1.0 · 201–500 ×1.6 · 501–1000 ×2.5 · >1000 custom quotation · multi-school orgs group quotation.

**Status:** Accepted working proposals — **not published offers**.

## WORKING — Bundles (unpublished; not purchasable until included solutions operational)

| Bundle | Contents / price |
|--------|------------------|
| Essential School | GHS 950 / term |
| Complete School | GHS 1650 / term (excludes Learn) |
| Academic Excellence | Timetable + Academics + Teaching; GHS 680 before any approved discount |

Retain overlap protections. Bundles stay non-purchasable until included solutions are operational.

## WORKING — Subscription lifecycle policies

| Policy | Working decision |
|--------|------------------|
| Payment model | Prepaid |
| Billing intervals | Monthly, termly, annual supported |
| Annual discount | 10%, subject to an explicitly defined annual price basis |
| Eligible solution trial | 30 days (configurable; do not auto-convert without payment authorization) |
| Renewal grace | 14 days (configurable; permissions during grace remain OPEN detail) |
| Activation | After verified payment only |
| Upgrades | After confirmed additional payment |
| Downgrades | At next renewal |
| Cancellation | End of paid period |
| After expiry | Core accessible; authorized historical commercial records readable/exportable per retention policy |
| Record deletion | Never automatic on subscription expiry |
| Usage metering | SMS, WhatsApp, AI consumption are usage-based (charges OPEN) |

## OPEN activation (still block live/publication behaviour)

- Final published price books and market go-live
- Explicit monthly price schedules (do not invent)
- Tax rates / legally required invoice content
- Refund rules
- Upgrade proration calculations
- Grace-period operational permissions detail
- Automated renewal mandates / payment provider mandates
- Free Core hard-limit enforcement behaviour
- Fair-use enforcement detail for unlimited people records
- Group subscription allocation
- Historical commercial data retention periods
- Payment provider selection and live credentials
- Privileged step-up for commercial publish/refund/adjustment
- Platform administrator provisioning
- Child identity / recovery
- ViewComponent GHSA upgrade
- PostgreSQL backup/DR

Where an operation cannot safely function without an OPEN activation decision, keep it **unavailable** with an honest reason.
