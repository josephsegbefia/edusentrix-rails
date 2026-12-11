# ED2-06J — Formal commercial closure report

**Date:** 2026-12-11  
**Disposition:** **GO for local ED2-07 Timetable foundation development**  
**NO-GO:** final price publication · live payments · production billing · ED2-08 Finance

## Working commercial policies (accepted)

Recorded in `docs/reports/ED2-06_COMMERCIAL_POLICY_DECISIONS.md`:

- Free Core permanently free; proposed allowances configurable and **not hard-enforced**
- Ghana working price book + bundles accepted as **unpublished** working proposals
- Prepaid subscriptions; monthly/termly/annual; 10% annual discount basis TBD; 30-day trial; 14-day grace (configurable, gated)
- Paid activation after verified payment; downgrade at renewal; cancel at period end
- Core + historical_readonly after commercial expiry; no automatic record deletion
- Usage-based SMS/WhatsApp/AI metering interfaces (charges OPEN)

## Financial workflow evidence

Executable coverage in `test/services/commercial/*` and `test/integration/commercial_checkout_journey_browser_test.rb`:

| Scenario | Evidence |
|----------|----------|
| Server-authoritative quote | Quotation tests + browser quote screenshot |
| Isolated checkout + recorded verify | Checkout flow + journey browser |
| Atomic subscription/entitlement activation | Checkout + lifecycle tests |
| Duplicate/concurrent payment confirms | Lifecycle concurrency test |
| Amount/currency mismatch | Checkout + lifecycle tests |
| Expired quotes | Checkout flow test |
| Unauthorized/live-blocked callbacks | Recorded-vs-live flag test |
| Renewal retains price snapshot | Lifecycle renew test |
| Cancellation at period end | Lifecycle + browser journey |
| Expiry / historical_readonly | Lifecycle revoke access_mode |
| Core after commercial expiry | Journey + Gate assertions |
| Bundle overlap blocked | Size/bundle test |
| Immutable invoices | Checkout flow test |
| Pending reconciliation recovery | Reconcile service test |

Browser artefacts under `docs/acceptance/ED2-06/`:

- `desktop-checkout-product-available.png`
- `desktop-checkout-quote.png`
- `desktop-checkout-invoice-paid.png`
- `desktop-checkout-subscription-active.png`
- `desktop-checkout-subscription-cancelled.png`
- `desktop-core-after-expiry.png`
- `desktop-platform-publish-failclosed.png`

## Quality gate

| Gate | Result |
|------|--------|
| Full Rails suite (ED2-06J gate) | **477 runs / 4995 assertions / 0 failures / 0 errors / 0 skips** |
| Full Rails suite (after ED2-07A foundation) | **483 runs / 5015 assertions / 0 failures / 0 errors / 0 skips** |
| Brakeman | **0 warnings** |
| bundler-audit | ViewComponent GHSA retained (tracked) |
| Owner DB commercial rows | products/books/subs/invoices/payments = **0** |

## Remaining restrictions

- Do not publish Ghana (or other) price books without explicit authorization
- Do not enable `COMMERCIAL_LIVE_PAYMENTS` / live Paystack
- Platform commercial **publish** remains fail-closed (privileged step-up OPEN)
- Free Core hard limits, monthly schedules, tax, refunds, proration, auto-renew mandates remain OPEN activation items

## GO / NO-GO

| Scope | Decision |
|-------|----------|
| Local ED2-07A Timetable discovery/architecture/foundation | **GO** |
| Live billing / price publication / ED2-08 | **NO-GO** |
