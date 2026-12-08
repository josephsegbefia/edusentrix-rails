# ED2 — Domain and data architecture

**Status:** Proposed conceptual/logical model · No migrations created
**Priority invariants:** Financial integrity · Authorization · Academic calculation correctness

## 1. Modular domain ownership

| Package | Owns (canonical) | Shared consumers |
|---|---|---|
| Core/IAM | Identity, Membership, RoleGrant, Invitation, Session | All |
| Core/Org | Organisation, School, Campus, CountryPack | All |
| Core/People | Student, Staff, Guardian, Relationship | Finance, Academics, Attendance… |
| Core/Structure | Period, ClassGroup, Subject, Offering | Timetable, Academics, Attendance |
| Finance | FeeStructure, Invoice, Payment, Allocation, Credit, Expense | Connect reminders optional |
| Academics | AssessmentPlan, Score, ResultSnapshot, ReportCard | Connect release |
| Timetable | ScheduleVersion, Slot, Constraint, Conflict | Attendance optional |
| Connect | Mailbox, Conversation, Message, Delivery | Core identity |
| Attendance | AttendanceSession, Mark | — |
| Admissions | Application, Offer | People on enroll |
| Commercial | Plan, Subscription, Entitlement, Usage | All gated modules |
| Platform | Task, Notification, OutboxEvent, AuditEntry | All |
| Learn | LearningAccount, Progress (API-facing) | Guardian mediation |

Avoid Mongo collection → table 1:1. Prefer normalized relational models with explicit FKs and uniqueness.

## 2. Logical patterns

- **Money:** integer minor units + `currency` + `currency_exponent` (never float).
- **Ids:** UUID PKs; retain `legacy_mongo_id` crosswalk during migration.
- **Soft lifecycle:** `status` + timestamps; financial and released academic records prefer append-only corrections.
- **Uniqueness:** `(school_id, natural_key)` where applicable; payment provider refs unique globally per provider.
- **Idempotency:** keys on webhooks, invitation claim, outbox publish, job retries.
- **Concurrency:** optimistic locking (`lock_version`) on invoices, schedule versions, report cards.
- **Tenant isolation:** composite FKs including `school_id`; RLS optional (OPEN).

## 3. Transaction boundaries

- Invoice issue + installment generation: one transaction.
- Payment post + allocations: one transaction; outbox event after commit.
- Report release: freeze snapshot in one transaction.
- Timetable publish: validate hard conflicts then flip version status atomically.

## 4. Business rule → domain map

All 120 `BR-*` rules map to package responsibilities and future acceptance tests (see `V1_TO_V2_BUSINESS_RULE_TRACEABILITY.csv` + `ED2-00C_REQUIREMENTS_TRACEABILITY.csv`). Critical clusters: `BR-FIN-*`, `BR-IAM-*`, `BR-ACA-*`, `BR-COM-*`, `BR-PLAT-*`.

## 5. Archiving / deletion

- Operational delete ≠ financial erase. Prefer anonymize/export + retention windows (OPEN legal).
- Module deactivation retains data; access becomes read/export per commercial policy (OPEN O-07).

## 6. Domain events (contract sketch)

`school_id`, `actor_id`, `occurred_at`, `event_type`, `aggregate_type`, `aggregate_id`, `payload_version`, `payload`. Published via transactional outbox. Consumers: Turbo Streams, mobile invalidation, notifications, search indexers.
