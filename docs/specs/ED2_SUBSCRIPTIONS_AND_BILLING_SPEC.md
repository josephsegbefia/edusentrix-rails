# ED2 — Subscriptions and billing specification

**Checkpoint:** ED2-06  
**Companion:** `docs/architecture/ED2_COMMERCIAL_DOMAIN_ARCHITECTURE.md`, `docs/reports/ED2-06_COMMERCIAL_POLICY_DECISIONS.md`

## Concepts

| Concept | Meaning |
|---------|---------|
| Quote | Server-authoritative, expiring price snapshot |
| Invoice | Appsentrix subscription invoice (immutable when finalized) |
| Payment | Provider-verified fund movement; never client-asserted |
| Subscription | Commercial lifecycle for one or more solutions |
| Entitlement | Capability grant derived from subscription (or manual/platform grant) |

## Subscription states

`pending_activation` · `trialing` · `active` · `cancellation_scheduled` · `grace` · `expired` · `suspended` · `cancelled` · `pending_reconciliation`

Proposed commercial direction (not all activated):

- Paid activation only after verified payment
- Downgrade at next renewal
- Cancellation at end of paid period
- No automatic deletion of institutional records
- Grace period configurable; 14-day proposal **not approved**

## Payments

- Adapter: `recorded` (test/dev), `paystack` stub (no live network)
- Live payments require `COMMERCIAL_LIVE_PAYMENTS=true` **and** environment `live`
- Webhook: `POST /webhooks/commercial/payments` with server-side verification
- Idempotency on payment keys and provider event receipts

## Customer permissions (Core domain)

- `billing.subscription.read` — browse
- `billing.subscription.manage` — quote/checkout/cancel schedule (owner/bursar/org owner)
- `billing.invoices.read` — invoice history

## Platform permissions

- `platform.commercial.read|manage|publish`
- Publish fail-closed until privileged step-up approved

## Out of scope here

School fee invoices, parent payments, school bank accounts → ED2-08.
