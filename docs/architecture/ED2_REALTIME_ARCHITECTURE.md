# ED2 — Real-time synchronization architecture

**Status:** Proposed · Implements D-010 · Proposal **P-RT-001** pending approval
**Evidence debt:** V1 SSE/polling partial (R-13, R-30)

## Goals

Authorized relevant changes appear on connected clients without manual refresh. Sensitive success only after authoritative server confirmation. No promise of instantaneous delivery under all network conditions.

## Strategy (P-RT-001)

1. Domain service mutates DB in a transaction.
2. Outbox row written in same transaction.
3. After commit, publisher delivers to Solid Cable / adapters.
4. Subscribers filtered by tenant + permission + entitlement + record scope.
5. Clients apply event or invalidate query; on gap → reconcile endpoint.

## Channel model

- `school:{id}:workspace` — coarse invalidations.
- `school:{id}:record:{type}:{id}` — fine-grained where needed.
- Persona/school switch → unsubscribe old, subscribe new.
- Revocation → server disconnects unauthorized streams.

## Clients

- Web: Turbo Streams + Stimulus subscribers.
- Konect / Learn: authenticated websocket or equivalent mobile channel + REST reconcile (contract gated on repo audit).

## Ordering, duplicates, recovery

- Monotonic `outbox_id` / `stream_seq` per school.
- Consumers idempotent on `event_id`.
- Reconnect sends `last_seen_seq`; server replays or instructs full reconcile.
- Concurrent modification: clients honor server version / conflict errors.

## Latency targets (proposed, measurable)

| Class | Target (p95, healthy network) |
|---|---|
| Same-school UI invalidation | < 2s |
| Cross-user finance/attendance update | < 3s |
| Reconnect catch-up (≤100 events) | < 5s |

Degraded mode: polling reconcile fallback; banner when realtime unavailable.

## Observability

Publish lag, drop rate, unauthorized subscribe denials, client reconcile counts.
