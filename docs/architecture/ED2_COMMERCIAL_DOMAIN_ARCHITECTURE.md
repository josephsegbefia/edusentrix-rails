# ED2 — Commercial domain architecture

**Checkpoint:** ED2-06A–I  
**Status:** Implemented for local development (no live payments, no published Ghana offers)

## Boundary

Appsentrix SaaS billing (institutions → Appsentrix for EduSentrix subscriptions) is **separate** from ED2-08 school Finance (fees, collections, school bank accounts).

## Layered availability

1. Product identity (`Solutions::Catalogue`)
2. Catalogue publication / purchase status (`Commercial::Product`)
3. Implementation availability (`Commercial::ImplementationAvailability`)
4. Commercial entitlement (`SolutionEntitlement` via `Entitlements::Gate`)
5. Actor permission (`Authorization::Gate`)
6. Institutional resource scope
7. Usage allowance (`Commercial::Usage::AllowanceGate` — inactive until approved policies)

Entitlement never overrides authorization. Payment ≠ subscription ≠ entitlement ≠ implementation.

## Money

`Commercial::Money` uses integer minor units and `BigDecimal` scaling. Float currency arithmetic is rejected.

## Pricing

Versioned `Commercial::PriceBook` + `Commercial::Price` rows. Overlapping published books for the same market/currency are rejected. Ghana launch figures live in `config/commercial/ghana_draft_price_book.yml` and load only as **draft** via explicit admin action.

## Checkout

`Quotation` → immutable quote snapshot → `Checkout` invoice + pending subscription → provider verification → `Payments::Activation` → `EntitlementSynchronizer`.

Browser redirects are never proof of payment. Recorded/test adapters cannot activate live entitlements.

## Platform administration

`/platform/commercial` requires `platform_operator` + platform context. School roles never inherit Appsentrix privileges. Publication is fail-closed pending privileged step-up approval.
