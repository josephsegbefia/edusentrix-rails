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

## 8. Out of initial Finance scope

Full double-entry accounting, payroll GL, multi-entity consolidation — advanced/future. School Finance focuses on fee collections integrity.
