# ED2 — V1→V2 migration strategy

**Status:** Proposed · O-12 pending · Snapshot `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`
**Dirty branch:** SMS invitation work in progress on V1 — record dirty delta; prefer clean freeze tag before production rehearsal.

## Principles

- V1 stays operational; controlled school-by-school migration.
- Reproducible baseline + file fingerprints where available.
- Mongo ObjectId ↔ Postgres UUID crosswalk table.
- Dry runs, reconciliation reports, rollback limits (especially post-cutover payments).
- Do not invent missing refund semantics during transform (R-32).

## Workstreams

1. Discovery snapshot identification & fingerprint manifest.
2. Identity: email-required → phone-first; invitation pending queues; no silent merges.
3. Memberships/roles → presets; **P-001** Owner mapping from `billing_owner` + gaps.
4. People & guardian relationships.
5. Finance: balances, allocations, credits, payments, provider refs; sample reconcile before cutover.
6. Academics: prefer assessment-engine if P-ACA-001 approved; preserve released snapshots.
7. Timetable versions/slots.
8. Communications threads/messages/tokens.
9. Files/attachments URL crosswalk.
10. Subscriptions/entitlements/usage.
11. Learn accounts/progress (separate auth domain).

## Controls

Freeze window · backups · dual-write only if explicitly approved · communication plan · verification reports (counts, balance checksums, orphans, permission samples).

## Rollback

Pre-cutover: restore staging. Post-cutover payments: limited compensation playbooks — not naive DB rewind.
