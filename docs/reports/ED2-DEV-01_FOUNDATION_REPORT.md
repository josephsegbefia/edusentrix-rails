# ED2-DEV-01 Foundation Report

**Date:** 2026-12-08  
**Scope delivered now:** Dev Lab foundation + demo institutions/personas (ED2-02A–C slice)  
**Status:** Complete for current sequencing

## Delivered

- `/dev-lab` portal (light mode, separate from Design Studio)
- `DevLab.enabled?` — development/test + `DEV_LAB_ENABLED=true` only; production/staging rejected
- Deterministic demo catalogue (Sunrise / Oakwood / empty school)
- Approved-role personas including suspended/revoked memberships
- `demo_key` isolation marker on platform records
- Rake tasks: `demo:seed`, `demo:validate`, `demo:restore` (`CONFIRM=yes`)
- Read-only diagnostics for existing health/DB/API surfaces only
- Automated tests for enablement, production/staging denial, seed/restore safety

## Not delivered (by design)

- Persona session switching (ED2-03)
- Simulated SMS/email/OTP/payment adapters (progressive)
- Job/outbox/realtime diagnostics (ED2-02D–F)
- Business-domain demo records before their phases

## HOW TO TEST THIS FEATURE

1. Ensure Postgres on the existing isolated URL (commonly port 55432).
2. Run `bin/rails db:migrate` then `bin/rails demo:seed`.
3. Start/restart the owner-managed server with `DEV_LAB_ENABLED=true`.
4. Open http://127.0.0.1:3000/dev-lab
5. Browse Institutions and Personas — expect Sunrise Academy and Oakwood Prep.
6. Negative: unset/disable `DEV_LAB_ENABLED`, restart, confirm `/dev-lab` is 404.
7. Confirm marketing site and enquiries still work; `demo:restore` does not delete enquiries.

## Recommendation

Continue using Dev Lab as a lightweight companion. Do not expand it into a blocking phase before operational ED2-02D–F / ED2-03 work.
