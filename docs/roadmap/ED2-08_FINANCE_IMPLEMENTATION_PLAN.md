# Finance implementation plan

| Block | Consolidated output | Release evidence |
|---|---|---|
| ED2-08A | Accounting book and periods, configurable chart, financial accounts, exact journals, opening and reversal flows, team, maker-checker, Inbox, audit and setup | Isolated migration, database guards, concurrent operations, scoped authorization, signed-in browser journeys and design verification |
| ED2-08B | Fees, discounts, sponsors, billing, student/payer subledger, collections, payment plans, receipt and statement access, refunds and disputes | Reconciled opening receivables and invoice/allocation lifecycles, owner/parent authorization, publish and collection controls, professional revenue recognition and country validation |
| ED2-08C | Treasury statements, verified provider settlement, five reconciliation layers, matches and independent close | Replayed and duplicate evidence, negative/partial/batch/fee/reversal scenarios, match races, review, real institution settlement with separate approval |
| ED2-08D | Expenses, purchasing, suppliers, commitments, payable ledger, cashier/cash custody, petty cash, advances and budgets | Three-way matching, internal control, approval/execute/reconcile separation, restricted funds and variance checks |
| ED2-08E | Owner financial position, statements, forecasts, profitability, alerts, scenarios and briefs | Authorized ledger and verified bank basis, tested reserve and risk explanations, reconciled reporting, role-based owner experience |
| ED2-08F | Integrated financial acceptance | Independent accounting, legal, regulatory, provider, data-retention and security acceptance, release blockers checked |

Proceed to ED2-08B only after owner review of A and explicit authorization. Establish revenue recognition and deferred-revenue mapping first. Use views of original invoices, adjustments, payment allocations and payer responsibility with no editable balance field. Preserve the recorded scheduling suspension throughout Finance.
