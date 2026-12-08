# ED2 — Master acceptance strategy

**Status:** Proposed · Master §15 alignment

## Layers

Unit/domain · integration · API contract · tenant isolation · finance integrity · academic golden tests · timetable conflict tests · event/reconnect · a11y · browser E2E · low-bandwidth · security · visual (Design Studio) · performance · manual acceptance.

## Per-solution release gates

- Entitlement fail-closed.
- Realtime update without refresh for covered views (two clients).
- Missed-event recovery.
- Unauthorized subscription denied.
- Loading/empty/error; light/dark; wizards where required.
- No unapproved live provider dispatch in CI.

## Representative scenarios

SMS invite new/existing · wrong phone · expired invite · mailbox isolation · inbound quarantine · Timetable-only vs Finance-only onboarding · duplicate payment webhook · long import after navigate · concurrent edit · Learn guardian visibility · Konect+Learn contracts when repos available.

## Evidence rule

Missing test or environment = reported, never marked PASS.
