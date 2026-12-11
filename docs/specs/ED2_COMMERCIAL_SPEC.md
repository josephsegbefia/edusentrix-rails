# ED2 — Commercial and modular subscription architecture

**Status:** ED2-06A–I implemented for local development · Prices/providers/trial durations **OPEN** (O-07) · Live payments **NO-GO**

## Included Core

Identity, tenancy, people basics, entitlements engine, audit, localization shell, Solutions Centre, invitation SMS capability (metering OPEN), customer billing self-service permissions.

## Independently adoptable solutions

S-01…S-12 per product spec. Purchase requires implementation readiness **and** published purchasable commercial status. Konect is a delivery surface, not a SKU.

## Lifecycle

States: pending_activation → (trialing) → active → cancellation_scheduled / grace / expired / suspended / cancelled / pending_reconciliation.

Upgrades after verified payment; downgrades at renewal; cancellation at period end. Institutional records retained.

## Enforcement

Production entitlements **fail-closed**. Commercial entitlement ≠ RBAC permission — both required. Implementation availability still required for operations.

## Solutions Centre / marketplace

Truthful states only: Included with Core · Explore · Coming soon · Interest saved · Available to subscribe · Trial active · Active · Renewal due · Expired.

## Provider boundaries

Billing provider adapters isolated from school Finance ledgers (ED2-08). Recorded adapter for tests; Paystack stub only; live activation gated.
