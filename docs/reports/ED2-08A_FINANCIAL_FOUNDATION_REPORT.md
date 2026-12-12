# ED2-08A Finance foundation report

**Status** — Implemented for local owner review. Production activation remains gated by independent professional review, dependency remediation and owner authorization.

**Date** — 12 December 2026, Africa/Accra.

[Product specification](../specs/ED2-08_FINANCE_PRODUCT_SPEC.md) · [Architecture](../architecture/ED2-08_FINANCE_ARCHITECTURE.md) · [Implementation plan](../roadmap/ED2-08_FINANCE_IMPLEMENTATION_PLAN.md) · [Browser and test evidence](../acceptance/ED2-08A/README.md)

## Delivered capabilities

| Area | Local implementation and evidence |
|---|---|
| Scheduling suspension | Preserved the baseline at `fa00dee`. The roadmap records ED2-07S-R2-H2 implementation and the outstanding owner retest, Timetable acceptance and transition treatment. Historical evidence remains intact. |
| Institution ownership and country | Explicit accounting entity and one Ghana GHS book per school. Scope follows the institution, school, book, campus and where applicable treasury account. The country profile versions precision and rounding, and leaves tax unconfigured. |
| Setup and chart | Consolidated entity, jurisdiction, year and opt-in proposed chart. Account codes, class, grouping, hierarchy, posting status, archive and restore. Control and clearing accounts are protected from manual entries. Chart classifications with posted history are guarded in PostgreSQL. |
| Treasury foundation | Bank, mobile money, cash office, petty cash and clearing accounts can be recorded as unverified financial accounts. Assets, optional campuses, masked four-digit suffix, restricted designation. Balances derive from posted lines in the linked ledger account. No verified external balances are shown. |
| Journals | Prepared and reviewed manual entries, evidence-backed first opening balances and inverse journals for reversals. Exact minor units, posting-account checks, book/currency/period checks, independent limit-bound approval, reviewed versions, immutable postings and idempotent execution. |
| Periods | Non-overlapping accounting periods, open/closed status, closure with reason, controlled evidence-backed reopening and retained audit decisions. Book locking serializes close with posting. |
| Department | Existing staff identities and memberships, role templates, explicit custom responsibilities, book/campus/financial-account scope, visible grants and revocation requests. Access changes require independent owner review and fresh identity-bound verification. The role setup assumes an institution already has two authorized owners. |
| Inbox and approvals | Under-review, request information, reject, approve, save a new version, withdraw and apply actions. Assignment, due dates and priority on real requests, decision history and audit references. No eligible reviewer leaves the request pending. An authorization change blocks execution after an earlier approval. |
| Evidence | Classified institutional files with authenticated request scope, approved version association, existing private storage patterns, denied generic-file access and audited downloads. Database triggers protect finance audit rows and posted entries from ordinary SQL updates and deletes. |
| Workspace | Finance entry uses institution solution entitlement and membership. Shared workspace UI includes setup, the chart, treasury, periods, team, Inbox, request review and posted journals, plus example-only Design Studio compositions. |
| Later services | Five-layer reconciliation, typed cross-solution contracts, mobile access, notifications and scoped event invalidation specified for later blocks. No financial payment execution, statement matching, statutory tax, FX, provider connection, timetable dependency or mobile application change is part of this slice. |

## Verification

| Gate | Result |
|---|---|
| Full Rails suite | 601 runs, 5,642 assertions, 0 failures, 0 errors, 0 skips. Run before final shared table and evidence-check refinements. |
| Finance regression and browser | 6 runs, 77 assertions, 0 failures, 0 errors, 0 skips. Final focused results are in [final-finance.log](../acceptance/ED2-08A/checks/final-finance.log). Includes balanced posting, exact amounts, invalid/cross-book accounts, closed periods, stale approvals, approval limits, revocation, retries, reversal, request visibility and evidence downloads. |
| Concurrency and empty schema load | 1 run, 7 assertions, 0 failures, 0 errors, 0 skips. Two PostgreSQL backends competed for approval and duplicate posting, producing one approval and one journal. The second database was loaded from the checked-in Ruby schema with database guards. |
| Migration | Applied `20261212120000_ed2_08a_finance_foundation.rb` to an isolated copy of the baseline schema on PostgreSQL 16. `btree_gist` was enabled for period exclusion. Confirmed new schema version and reopened a separate database from the schema snapshot. |
| Design and security | Zeitwerk, Tailwind, design tokens and Git whitespace checks passed. Brakeman final scan reported 0 errors and 0 warnings. Initial warnings about unconstrained attributes led to explicit in-scope asset/campus lookup and role-template validation at the policy boundary. |
| Dependency audit | Release blocker. Existing `image_processing` GHSA-jm85-wxjw-3vv5 and GHSA-v99p-m5vm-fqqc and `view_component` GHSA-8qw7-6phv-7q6p remain unresolved. No dependency upgrades or waivers were introduced. |

Actual browser acceptance used four synthetic identities and the simulated SMS adapter. It exercised book setup, template confirmation, chart and cash account creation, a submitted access request, second-owner OTP approval, independent opening-balance approval and posting, reading private evidence, reversal, period close and reopening, and denied direct requests for an unauthorized or account-only user. The service test also issues a rejected self-approval attempt. Setup was reviewed at 1440, 1280, 768 and 390px. The browser also exercised a narrow approval page and account-scoped mobile view. The owner’s own records and signed-in session remain outside this test evidence.

## Boundaries and owner review

- Institutional scopes wider than a school book, additional legal ownership mappings, departments, education groups, cost centres and detailed fund ledgers need dedicated assignment dimensions. Account-only users can see scoped treasury accounts and their balances, while journal and book aggregates remain outside that scope.
- The proposed chart and manual transaction limits need institution accounting review. Opening imports currently use reviewed, evidenced manual account mapping. Historical receivables/payables imports and automated reconciliation require their subledgers. Material edit history is attributable through versioned events and decision digests. The current record contains the current payload and individual actions, not a complete archive of draft payload bodies.
- Advanced approval stages, separate mandatory execution roles, expiry schedules, external-auditor invitations and time-bound delegation are specified extension points. The current control enforces one eligible independent reviewer and separates approval from the apply/post action.
- Statement evidence ingestion, multi-currency conversion, provider and bank integrations, financial search and exports, and finance-specific jobs and realtime delivery are not exercised because their operational endpoints are reserved. Subscription expiration preserves history. Historical read-only and export policy still requires owner approval.
- Validate the chart, opening policy, accounting basis, closing controls and statutory retention with a qualified Ghanaian accountant. Verify tax and certified invoice treatment with applicable Ghana Revenue Authority guidance, and confirm the provider and settlement model against the Bank of Ghana register before activating payments. Set a production malware scanning and storage retention policy for financial evidence. Local test results do not constitute professional certification.

The owner-managed development database and processes were left alone. All synthetic data, OTP and browser activity were confined to disposable test databases, and no live provider was activated. The owner migration is `20261212120000_ed2_08a_finance_foundation.rb`. Before applying it, verify the selected database, its backup and permission to enable `btree_gist`. Review the isolated captures first. If authorized, apply the migration to the selected environment and verify access with an explicitly entitled school and authorized owner. An active institution-level or school-level Finance entitlement is needed for workspace access. Commercial prices and subscriptions require their existing separate publication process.

ED2-08B should begin with fee and payer applicability, tuition invoice issuance, source-specific posting and auditable account statements. Advance payments, receipts, allocations, discounts, refunds and collection cases should build on that receivables subledger. Finance is at the ED2-08A owner review checkpoint. Scheduling remains suspended.
