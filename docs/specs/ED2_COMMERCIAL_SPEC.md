# ED2 — Commercial and modular subscription architecture

**Status:** Proposed · Prices/providers/trial durations **OPEN** (O-07) · **P-COMCL-001** pending

## Included Core

Identity, tenancy, people basics, entitlements engine, audit, localization shell, Solutions Centre, invitation SMS capability (metering OPEN).

## Independently adoptable solutions

S-01…S-12 per product spec; activation checks dependencies; deactivation retains data with defined read/export (OPEN details).

## Lifecycle (design)

trial → active → past_due/grace → restricted/read-only → cancelled → retention/export. Upgrades/downgrades; bundles; multi-school plans; currency-aware price books.

## Enforcement

Production entitlements **fail-closed** (R-31). Unknown feature keys rejected. No module activation bypasses authorization. Commercial entitlement ≠ RBAC permission — both required.

## Solutions Centre

Plain-language value, prerequisites, pricing (when approved), trial CTA, usage meters, activate/deactivate.

## Provider boundaries

Billing provider adapters isolated from school Finance ledgers.
