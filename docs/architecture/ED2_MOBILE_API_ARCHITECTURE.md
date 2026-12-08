# ED2 — Mobile API architecture (Konect + Learn)

**Status:** Provisional · **Gated** until mobile repo audit (R-10, O-08) · D-006

## Shared principles

- Versioned JSON `/api/v1` (and `/api/v1/learn` namespace for Learn-specific).
- Shared phone-first auth tokens; Learn child accounts may use guardian-mediated credentials (OPEN O-02).
- Contract tests from OpenAPI; stale V1 checklist not authoritative (P-004).
- Realtime subscriptions scoped; push notifications for durable events.
- Offline: read-cache + mutation queue with conflict recovery — details after repo inspection.
- Independent app release cycles; backend compatibility windows documented.
- Shared design tokens; mobile-specific components allowed.
- **Do not invent** existing Expo implementation details — repos missing.

## Konect surfaces

Parents, teachers, admins, bursars, owners: identity, role/school switch, fees, attendance, approvals, results, communications, notifications, task status.

## Learn surfaces

Explore, Daily Quest, Leo Tutor, activities, curriculum content, progress, achievements, practice, teacher-assigned work, guardian-visible progress. Distinct product — not a thin web wrapper.

## Independent learners

**PROPOSED** commercial/identity model — requires owner approval (O-08). Not an approved requirement.

## Migration of apps

Provisional: point apps at Rails after contract freeze; dual-run against V1 only with approved plan. Repository audit is a mandatory gate before detailed contract approval.
