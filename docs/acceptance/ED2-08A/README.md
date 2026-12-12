# Finance local acceptance

All captures show synthetic test records created on a private PostgreSQL cluster. No owner-managed service or financial provider participated. The Finance workspace follows the existing workspace header and card system. The review task puts the amount, party, accounting lines, reason and evidence beside the decision. Setup requires explicit account-template confirmation. Mobile views stack cards, and wide tables scroll inside a keyboard-reachable region.

| Capture | Actual browser state |
|---|---|
| [Setup desktop](setup-desktop.png), [laptop](setup-1280.png), [tablet](setup-768.png), [mobile](setup-390.png) | Consolidated entry before creating an accounting book |
| [Finance overview](finance-overview.png) | Chart configured and an unverified cash office linked to its asset account |
| [Independent review](independent-review-required.png), [applied access](access-approved.png) | Maker sees the control, another owner verifies identity with simulated OTP, and the grant is applied |
| [Approval desktop](owner-approval-details.png), [approval mobile](approval-mobile.png) | The independent reviewer sees GHS 120.50, the source, lines and evidence |
| [Opening journal](opening-posted.png), [reversal](reversal-posted.png) | Separate posted journal actions and verified balances. The original remains intact after reversal. |
| [Period closed](period-closed.png), [period reopened](period-reopened.png) | Independent period decisions and reopening evidence |
| [Account scope](account-scope-mobile.png) | An authorized account reader sees only the assigned financial account. Direct request and evidence access is gated. |

## Reproduction

Use PostgreSQL 16 or the approved deployment version and a private test database loaded from the baseline schema. Apply `20261212120000_ed2_08a_finance_foundation.rb` in test mode. Confirm the database name and test environment before running tests. Run `bin/rails test test/services/finance/workflow_test.rb test/integration/workspace_finance_browser_test.rb` with `COMMUNICATIONS_SMS_ADAPTER=test`, `PARALLEL_WORKERS=1` and `FINANCE_BROWSER_EVIDENCE` set to the evidence directory. Browser verification uses Chrome and Selenium and writes through the normal workspace routes.

The concurrency check runs separately with `bin/rails test docs/acceptance/ED2-08A/checks/concurrency_test.rb`. It requires a fresh database named `ed2_finance_concurrency_test` under a private Unix socket path beginning with `/tmp/ed2-finance.`. Load the current schema first. The check commits synthetic rows to allow competing connections and leaves them in that disposable database.

Exact results and the dependency advisories are under [checks](checks). The [foundation report](../../reports/ED2-08A_FINANCIAL_FOUNDATION_REPORT.md) lists accepted local behavior, remaining controls and deployment prerequisites.
