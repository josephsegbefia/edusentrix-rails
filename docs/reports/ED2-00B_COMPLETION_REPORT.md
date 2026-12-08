# ED2-00B Completion Report

**Checkpoint:** ED2-00B — Business rule extraction
**Date:** 2026-12-08
**Recommendation:** **GO** for owner review of rule catalogues; **NO-GO** for ED2-00C until acceptance.

---

## 1. ED2-00A closure results

| Check | Result |
|---|---|
| Required 00A deliverables | Pass |
| 92 unique feature IDs; evidence paths | Pass |
| R-26–R-30; V1-F-0101 partial; V1-F-1501 paths | Pass |
| D-001–D-010 preserved | Pass |
| V1 porcelain vs 00A baseline | Pass (unchanged) |
| Unauthorized 00A implementation | Pass |
| Rails scaffold in V2 workspace | **Noted** — present from separate activity (~11:55); not created by ED2-00A discovery agent; 00B did not implement business features in Rails |
| Owner conditional acceptance | Granted |
| **ED2-00A status** | **CLOSED** |

---

## 2. Total extracted business rules

**120** stable `BR-*` rules in `V1_TO_V2_BUSINESS_RULE_TRACEABILITY.csv`.

## 3. Rule counts by domain

| Domain | Count |
|---|---:|
| ACA | 13 |
| ADM | 2 |
| ATT | 3 |
| COM | 8 |
| COMCL | 9 |
| COMMU | 1 |
| FIN | 20 |
| IAM | 23 |
| KON | 3 |
| LEARN | 3 |
| LEO | 2 |
| LIB | 2 |
| LOC | 4 |
| MTG | 1 |
| PLAT | 12 |
| RPT | 1 |
| STORE | 2 |
| TEA | 3 |
| TIM | 6 |
| WRK | 2 |

**Behaviour:** {'verified-source': 112, 'partial': 5, 'unknown': 1, 'intended-spec': 2}
**Disposition:** {'improve': 54, 'keep': 45, 'consolidate': 5, 'remove-candidate': 3, 'unknown': 1, 'defer': 12}
**Confidence:** {'high': 71, 'medium': 44, 'low': 5}

## 4. Feature-to-rule coverage

| Metric | Value |
|---|---:|
| ED2-00A features | 92 |
| Features linked from ≥1 rule | 74 |
| Features marked `00B-unmapped-rule` | 18 |

Unmapped features are mostly narrower UI surfaces already inventoried in ED2-00A; they remain in scope for ED2-00C prioritization. Linked features have `rules:BR-…` markers in `open_questions`.

## 5. Critical financial invariants

- Minor units with exact installment remainder distribution (BR-FIN-0001/0002).
- Invoice paid iff Σ paid ≥ Σ amount; draft without issueDate (BR-FIN-0004).
- Auto-allocation by `sortOrder` then `createdAt`; manual cannot exceed outstanding (BR-FIN-0006).
- Paystack posting idempotent on provider reference; **PaymentIntent** authoritative over metadata labels (BR-FIN-0007).
- Checkout concurrency windows (BR-FIN-0008).
- GHS/×100 localization debt (BR-FIN-0001).
- Refund/reversal symmetry **unknown** (BR-FIN-0016 / R-32).

## 6. Academic calculation rules

- `finalScore = Σ weightedScore`; then `RoundingRule` (BR-ACA-0001/0002).
- Grade boundaries inclusive; pass from `isPassing` else `passMark` (BR-ACA-0003).
- Report approve/release state machine (BR-ACA-0005).
- Legacy gradebook retired; **proposal P-ACA-001** assessment-engine canonical (BR-ACA-0004) — **not auto-approved**.
- NaCCA presets are defaults, not sole global logic (BR-ACA-0006/0013).

## 7. Authorization and tenant isolation findings

- Membership SoT; User.role/schoolId deprecated (BR-IAM-0002).
- No `school_owner`; `billing_owner` closest (BR-IAM-0004).
- bursar/staff/parent/student empty RBAC baselines; subroles ignored (BR-IAM-0005).
- SMS dispatch fail-closed; Ghana phone only; claim requires verified matching phone; email never auto-verified (BR-IAM-0007/0008/0009).
- Tenant isolation app-level via `schoolId` + membership — route-level audit still needed (BR-IAM-0017).
- Subscription enforcement flag currently opens access (BR-COMCL-0003 / R-31).
- Dev teacher login route risk (BR-IAM-0023 / R-33).

## 8. Communication routing risks

- Tokenized reply aliases bind school/platform/billing + token (BR-COM-0001).
- Inbound fallback chain and unrouted attach — tenant consistency hypotheses (BR-COM-0002; R-08).
- Outbound rejects schoolId mismatch (BR-COM-0003).
- Inbound email ≠ guardian entitlement (BR-COM-0006).
- WhatsApp stub; SMS Arkesel (BR-COM-0004).

## 9. Ghana-specific assumptions

See `ED2-00B_LOCALIZATION_GAP_REGISTER.md`: phone +233, GHS/×100, Basic/SHS, NaCCA, Accra TZ, Ghana banks/regions, Arkesel, Paystack, Learn ghanaian-languages.

## 10. Conflicting and incomplete rules

| Item | Class |
|---|---|
| Email-required User vs phone-first V2 | conflicting |
| Email invitations vs D-004 SMS-only | conflicting |
| Enforcement flag open vs MOD fail-closed | conflicting |
| Dual academics engine vs legacy shims | consolidating (proposal) |
| Refunds/reversals | unknown |
| Room conflicts in timetable detector | incomplete vs TIM-01 aspirations |
| Mobile UI behaviour | missing evidence (repos) |
| Full SoD depth for all finance actions | medium confidence |

## 11. Proposed improvements requiring approval

P-ACA-001, P-001, P-COMCL-001, P-RT-001, P-IAM-001 (see decision ledger). Prices/providers remain O-02–O-07.

## 12. Missing evidence and blockers

- Konect/Learn mobile app repositories (O-08).
- Production enforcement flag actual value unknown (not reading secrets).
- Dirty V1 SMS branch vs HEAD still unclean freeze.
- ED2-00C not started (by design).

## 13. Documentation created or modified

**Created:**
- `docs/discovery/ED2-00B_BUSINESS_RULE_CATALOGUE.md`
- `docs/discovery/V1_TO_V2_BUSINESS_RULE_TRACEABILITY.csv`
- `docs/discovery/ED2-00B_FINANCIAL_RULES.md`
- `docs/discovery/ED2-00B_ACADEMIC_RULES.md`
- `docs/discovery/ED2-00B_IDENTITY_AND_AUTHORIZATION_RULES.md`
- `docs/discovery/ED2-00B_TIMETABLE_AND_TEACHING_RULES.md`
- `docs/discovery/ED2-00B_COMMUNICATION_RULES.md`
- `docs/discovery/ED2-00B_COMMERCIAL_RULES.md`
- `docs/discovery/ED2-00B_PLATFORM_AND_OPERATIONAL_RULES.md`
- `docs/discovery/ED2-00B_MOBILE_INTEGRATION_RULES.md`
- `docs/discovery/ED2-00B_LOCALIZATION_GAP_REGISTER.md`
- `docs/discovery/ED2-00B_REMAINING_DOMAIN_RULES.md` (additional)
- `docs/reports/ED2-00B_COMPLETION_REPORT.md`

**Updated:** ED2-00A completion/closure notes, feature traceability CSV, risk register (R-31–R-34), decision ledger, development roadmap.

## 14. Validation results

| Check | Result |
|---|---|
| CSV parse; unique rule IDs | Pass (120 unique) |
| Required domain docs exist | Pass |
| V1 read-only (porcelain vs 00A baseline) | Pass |
| No ED2-00C started | Pass |
| No live SMS/email/payments/DB mutation by agent | Pass |
| Tests executed | **No** (not required; tests cited as evidence only) |
| Master D-001–D-010 preserved | Pass |

## 15. GO/NO-GO for ED2-00C

| Question | Recommendation |
|---|---|
| Owner review of ED2-00B? | **GO** |
| Start ED2-00C now? | **NO-GO** until acceptance |
| Implement Rails business domains? | **NO-GO** |
| Silent resolution of conflicts? | **NO-GO** (flagged instead) |

**Overall:** **GO for review.** **NO-GO for ED2-00C** without owner acceptance.

## 16. Closure verification (2026-12-08)

| Check | Result |
|---|---|
| 120 unique rule IDs | Pass |
| Required domain documents | Pass |
| Domain counts reconcile | Pass (IAM 23, FIN 20, ACA 13, PLAT 12, COMCL 9, COM 8, TIM 6, TEA 3, LOC 4, LEARN/KON 3 each, remaining as catalogued) |
| 92 features represented | Pass |
| 18 unmapped features tracked | Pass |
| Failed-agent output not incorporated | Pass (agents errored; extraction was direct) |
| V1 vs discovery baseline | Pass unchanged |
| Unauthorized implementation by 00B | Pass (docs only) |
| Owner conditional acceptance | Granted |

**Closure decision:** ED2-00B **CLOSED**. Proceed to ED2-00C.

---

## Mandatory closure verification (post conditional acceptance)

**Date:** 2026-12-08 · **Owner:** conditional acceptance granted · **Verifier:** ED2-00C kickoff

| Check | Result |
|---|---|
| 120 unique BR IDs | Pass |
| Domain documents present | Pass |
| Counts/classifications reconcile | Pass |
| Evidence paths valid (sampled) | Pass |
| 92 features represented | Pass |
| 18 unmapped tracked | Pass |
| Failed-agent output excluded | Pass |
| V1 discovery SHA unchanged by program | Pass (`f87810e8…`; dirty SMS baseline unchanged by agents) |
| No unauthorized impl/prod ops | Pass |
| **ED2-00B** | **CLOSED** — ED2-00C authorized and executed |
