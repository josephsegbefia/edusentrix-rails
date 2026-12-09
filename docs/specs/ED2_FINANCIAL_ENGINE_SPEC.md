# ED2 — Financial engine specification

**Status:** Proposed · FIN · Distinguishes school Finance solution from advanced accounting
**Do not invent:** Full double-entry GL · Unspecified refund policy (R-32 / BR-FIN-0016 OPEN)

## 1. Money model

- Store amounts as **integer minor units** + ISO currency + **currency_exponent** from country pack.
- No IEEE floats in calculations.
- Ghana GHS×100 is a **pack configuration**, not global logic (D-002).

## 2. Invoice lifecycle

draft → issued → (partially_paid) → paid | void | written_off (governed)
Issue stamps `issue_date`, generates installments with **exact remainder distribution** (BR-FIN-0002).
Paid iff Σ allocations ≥ Σ amounts (BR-FIN-0004).

## 3. Payments and allocation

- Partial payments allowed.
- Auto-allocation: installment `sort_order` then `created_at`; manual cannot exceed outstanding (BR-FIN-0006).
- Overpayments → credit balance; never silently ignore.
- Scholarships/waivers/discounts: explicit adjustment documents with actor + reason.
- Provider posting idempotent on provider reference; PaymentIntent (or V2 equivalent) authoritative over metadata labels (BR-FIN-0007).
- Checkout concurrency windows preserved as acceptance tests (BR-FIN-0008).

## 4. Credits, refunds, reversals, credit notes

- Credits first-class.
- **Refunds/reversals:** V1 semantics **unknown** — remain visible gap R-32; no silent invention.
- Credit notes / financial adjustments: append-only correction trail; immutable posted payment rows preferred.
- Reversals create compensating entries rather than deleting history.

## 5. Expenses and payouts

- Expense requests with maker/checker separation where configured.
- Payout destination changes = privileged + step-up + audit.
- Historic platform fee/payout obligations must not change silently (R-07).

## 6. Reconciliation and reporting

- Provider settlement vs internal payments.
- Arrears, collections, cashier sessions, receipt reprint under audit.
- Reports are read models; cannot mutate balances.

## 7. Authorization

Bursar/accountant/cashier presets; owner approvals for sensitive ops; parents pay/view own wards only; entitlements fail-closed. Persona never bypasses tenant isolation.

## 8. Institutional financial accounts (owner-approved · implement in ED2-08)

Country-aware institutional financial accounts are a required Finance capability. Documented during ED2-04; **not implemented in ED2-04A–E**.

ED2-08 must accommodate:

| Capability | Requirement |
|---|---|
| Account types | Multiple bank accounts; mobile money wallets; cash and petty cash |
| Purpose | Account purposes (fees, payroll, petty cash, etc.) |
| Settlement | Primary and secondary settlement destinations |
| Ownership | Account ownership and verification status |
| Locale | Country and currency configuration via country packs |
| Providers | Provider-independent payment and settlement interfaces |
| Connections | Supported financial-data connections where available |
| Balances | Recorded versus synchronized balances (never assume sync) |
| Statements | Statement imports |
| Reconciliation | Match provider/settlement activity to internal payments |
| Routing | Category-based settlement routing where supported |
| Audit | Audited financial account changes |

**Hard rules**

- Prefer direct settlement through appropriately licensed payment providers.
- Do **not** collect banking passwords or mobile money PINs.
- Do **not** assume every provider supports balance access, transaction synchronization, wallet settlement, or every country.
- Unsupported countries retain manual-account and statement-import options.
- Financial authority remains distinct from school ownership.
- Sensitive account operations require approved step-up authentication (O-02) and separation of duties — fail-closed until those mechanisms are decided.

## 9. Out of initial Finance scope

Full double-entry accounting, payroll GL, multi-entity consolidation — advanced/future. School Finance focuses on fee collections integrity and institutional financial accounts ( §8 ).
