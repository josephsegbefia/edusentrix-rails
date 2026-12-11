# ED2-06A–I — Consolidated commercial platform report

**Date:** 2026-12-11  
**Disposition:** **GO for local owner commercial-policy review** · **NO-GO** for live payments, published Ghana offers, production billing, ED2-07/08

## 1. ED2-05 local closure disposition

| Item | Result |
|------|--------|
| Owner acceptance | Recorded — local progression into ED2-06 authorized |
| Evidence reused | 450 runs / 4855 assertions / 0 failures; Brakeman 0; `docs/acceptance/ED2-05/` |
| Live external delivery | **Not claimed** |
| Manual authentication soak | **Not newly claimed** |
| Live provider / production gates | **Preserved NO-GO** |

## 2. Commercial architecture

- Domain: `Commercial::*` models + services
- SaaS billing (Appsentrix↔institution) isolated from ED2-08 school Finance
- Integer minor-unit money (`Commercial::Money`); Float rejected
- Docs: `docs/architecture/ED2_COMMERCIAL_DOMAIN_ARCHITECTURE.md`, `docs/specs/ED2_SUBSCRIPTIONS_AND_BILLING_SPEC.md`, `docs/reports/ED2-06_COMMERCIAL_POLICY_DECISIONS.md`

## 3. Product catalogue

- Extends `Solutions::Catalogue` via `Commercial::Product` + `Commercial::ProductCatalogue`
- Distinguishes identity / publication / purchase / implementation / entitlement
- Unimplemented products are not purchasable; interest save preserved
- Konect not a SKU; Learn per-learner model documented separately

## 4. Pricing and versioning

- Versioned `PriceBook` / `Price` with overlap protection for published books
- Size bands: declared / measured / approved_contractual
- Ghana draft YAML + `DraftPriceBookLoader` — **draft only**, never auto-published into owner DB
- Quotation engine is server-authoritative; client totals rejected

## 5. Bundles and promotions

- Configurable bundles/promotions tables + draft Ghana bundle definitions
- Overlap with existing subscriptions blocked (`Ambiguous`) rather than inventing stacking
- Trials/coupons scaffolded as draft; not auto-activated

## 6. Subscription lifecycle

States: pending_activation, trialing, active, cancellation_scheduled, grace, expired, suspended, cancelled, pending_reconciliation

Implemented transitions: activate after verified payment, schedule cancellation at period end, expire/suspend/revoke entitlements. Grace/proration/auto-renewal remain unavailable until approved.

## 7. Billing and payment foundation

- Invoices with immutable finalized snapshots; concurrency-safe invoice numbers
- Recorded payment adapter + Paystack stub (no live network)
- Webhook verifier with amount/currency/ownership checks and duplicate-event safety
- Atomic activation with `pending_reconciliation` on entitlement failure
- Live payments require `COMMERCIAL_LIVE_PAYMENTS` + environment `live`

## 8. Entitlement synchronization

- `Commercial::EntitlementSynchronizer` writes `SolutionEntitlement` (source/subscription/access_mode/window)
- Reuses `Entitlements::Gate` — no competing architecture
- Operational availability still requires implementation ∧ entitlement ∧ permission

## 9. Usage and allowance architecture

- `Commercial::Usage::AllowanceGate` + draft `AllowancePolicy` (unlimited representable)
- Reuses communications usage ledger; no unapproved free-plan quotas activated

## 10. Marketplace

- Extended Solutions experience; Billing nav for invoices/subscriptions
- Truthful empty/discovery states; no fake checkout for unimplemented products

## 11. Appsentrix administration

- `/platform/commercial` — `platform_operator` + platform context required
- School roles forbidden (verified)
- Draft price book load allowed; **publish fail-closed** pending privileged step-up

## 12–13. Verification highlights

Financial integrity and authorization isolation covered in `test/services/commercial/*` (tampered totals, mismatches, duplicates, expired quotes, unpublished products, overlap, invoice immutability, platform isolation, Core retention).

## 14. Full test totals (final gate)

| Gate | Result |
|------|--------|
| Rails suite | **470 runs / 4936 assertions / 0 failures / 0 errors / 0 skips** |
| Brakeman | **0 warnings** |
| bundler-audit | ViewComponent GHSA retained (advisory; not newly introduced) |
| Assets | Precompile succeeded |
| Owner DB commercial rows | products/books/subs/invoices/payments = **0** (no fake seed) |

## 15. Browser evidence

`docs/acceptance/ED2-06/`:

- `{desktop,tablet,mobile}-marketplace.png`
- `{desktop,tablet,mobile}-product-detail.png`
- `{desktop,tablet,mobile}-billing-empty.png`
- `{desktop,tablet,mobile}-subscriptions-empty.png`
- `desktop-platform-forbidden.png`

## 16. No-fake-data compliance

Owner-managed development DB not reset. No commercial customers/subscriptions/invoices/payments seeded. Ghana prices remain YAML + optional draft load. Test fixtures isolated to test DB.

## 17. Unapproved policy decisions

Final prices · monthly schedules · trial durations · free Core allowances · grace · proration · refunds · tax/invoice compliance · auto-renewal · group allocation · historical commercial access · retention · payment provider selection · privileged step-up · platform admin provisioning · child identity · ViewComponent GHSA · PG backup/DR

## 18. Security and provider gates

Live SMS/email/WhatsApp/push/payments **NO-GO**. Platform publish **unavailable**. Test/recorded payments cannot activate live entitlements.

## 19. Owner review URLs (local)

Assuming owner `bin/dev` on default port:

- Marketplace: `/workspace/solutions`
- Product detail: `/workspace/solutions/timetable`
- Billing history: `/workspace/billing/invoices`
- Subscriptions: `/workspace/billing/subscriptions`
- Platform commercial (platform operator only): `/platform/commercial`
- Price books: `/platform/commercial/price_books`

## 20. GO / NO-GO

| Scope | Recommendation |
|-------|----------------|
| Local ED2-06 foundation for owner commercial policy review | **GO** |
| Publish Ghana prices / activate live Paystack / charge customers | **NO-GO** |
| Begin ED2-07 Timetable or ED2-08 school Finance | **NO-GO** — stop for consolidated owner review |

**Stop condition met.** Awaiting owner commercial policy approvals before publishing offers or starting Timetable.
