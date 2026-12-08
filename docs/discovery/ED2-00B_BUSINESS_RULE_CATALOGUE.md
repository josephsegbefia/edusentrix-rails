# ED2-00B — Business rule catalogue

**Status:** Complete for owner review (extraction; tests not executed)
**Snapshot:** `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`
**V1:** `/Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-web-nextjs` (read-only)
**Total rules:** 120

## Method
- Source of truth: V1 code, models, and tests (as evidence of intent, not pass proof).
- Specs used to label intended-spec where code incomplete.
- Conflicts and unknowns flagged; no silent resolution.
- Stable IDs `BR-<DOMAIN>-####`.
- Linked to ED2-00A `V1-F-####` and master requirement IDs where mapped.

## Counts by domain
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

## Behaviour class mix
`{'verified-source': 112, 'partial': 5, 'unknown': 1, 'intended-spec': 2}`

## Disposition mix
`{'improve': 54, 'keep': 45, 'consolidate': 5, 'remove-candidate': 3, 'unknown': 1, 'defer': 12}`

## Document map
| Document | Domains |
|---|---|
| `ED2-00B_IDENTITY_AND_AUTHORIZATION_RULES.md` | IAM |
| `ED2-00B_FINANCIAL_RULES.md` | FIN |
| `ED2-00B_ACADEMIC_RULES.md` | ACA |
| `ED2-00B_TIMETABLE_AND_TEACHING_RULES.md` | TIM, TEA |
| `ED2-00B_COMMUNICATION_RULES.md` | COM |
| `ED2-00B_COMMERCIAL_RULES.md` | COMCL |
| `ED2-00B_PLATFORM_AND_OPERATIONAL_RULES.md` | PLAT |
| `ED2-00B_MOBILE_INTEGRATION_RULES.md` | LEARN, KON |
| `ED2-00B_LOCALIZATION_GAP_REGISTER.md` | LOC |
| `ED2-00B_REMAINING_DOMAIN_RULES.md` | ATT, ADM, LIB, STORE, WRK, COMMU, LEO, RPT, MTG |
| `V1_TO_V2_BUSINESS_RULE_TRACEABILITY.csv` | all |

## Feature coverage note
ED2-00A defined 92 feature rows. This catalogue prioritizes invariant-bearing workflows; not every UI page has a distinct rule. Unmapped UI surfaces remain discoverable via ED2-00A inventory for ED2-00C scoping.

## Proposed improvements requiring approval (not decided)
| ID | Proposal |
|---|---|
| P-ACA-001 | Canonical academic path = assessment-engine; legacy gradebook read/migration only |
| P-001 (ledger) | billing_owner → School Owner + separate billing roles |
| P-COMCL-001 | Add feature keys for Timetable/Attendance/Library/Commerce; fail-closed enforcement on |
| P-RT-001 | Replace SSE/polling patchwork with transactional outbox + Action Cable / mobile invalidation |
| P-IAM-001 | International E.164 phone identity replacing Ghana-only normalization |

## Index of all rule IDs
BR-ACA-0001, BR-ACA-0002, BR-ACA-0003, BR-ACA-0004, BR-ACA-0005, BR-ACA-0006, BR-ACA-0007, BR-ACA-0008, BR-ACA-0009, BR-ACA-0010, BR-ACA-0011, BR-ACA-0012, BR-ACA-0013, BR-ADM-0001, BR-ADM-0002, BR-ATT-0001, BR-ATT-0002, BR-ATT-0003, BR-COM-0001, BR-COM-0002, BR-COM-0003, BR-COM-0004, BR-COM-0005, BR-COM-0006, BR-COM-0007, BR-COM-0008, BR-COMCL-0001, BR-COMCL-0002, BR-COMCL-0003, BR-COMCL-0004, BR-COMCL-0005, BR-COMCL-0006, BR-COMCL-0007, BR-COMCL-0008, BR-COMCL-0009, BR-COMMU-0001, BR-FIN-0001, BR-FIN-0002, BR-FIN-0003, BR-FIN-0004, BR-FIN-0005, BR-FIN-0006, BR-FIN-0007, BR-FIN-0008, BR-FIN-0009, BR-FIN-0010, BR-FIN-0011, BR-FIN-0012, BR-FIN-0013, BR-FIN-0014, BR-FIN-0015, BR-FIN-0016, BR-FIN-0017, BR-FIN-0018, BR-FIN-0019, BR-FIN-0020, BR-IAM-0001, BR-IAM-0002, BR-IAM-0003, BR-IAM-0004, BR-IAM-0005, BR-IAM-0006, BR-IAM-0007, BR-IAM-0008, BR-IAM-0009, BR-IAM-0010, BR-IAM-0011, BR-IAM-0012, BR-IAM-0013, BR-IAM-0014, BR-IAM-0015, BR-IAM-0016, BR-IAM-0017, BR-IAM-0018, BR-IAM-0019, BR-IAM-0020, BR-IAM-0021, BR-IAM-0022, BR-IAM-0023, BR-KON-0001, BR-KON-0002, BR-KON-0003, BR-LEARN-0001, BR-LEARN-0002, BR-LEARN-0003, BR-LEO-0001, BR-LEO-0002, BR-LIB-0001, BR-LIB-0002, BR-LOC-0001, BR-LOC-0002, BR-LOC-0003, BR-LOC-0004, BR-MTG-0001, BR-PLAT-0001, BR-PLAT-0002, BR-PLAT-0003, BR-PLAT-0004, BR-PLAT-0005, BR-PLAT-0006, BR-PLAT-0007, BR-PLAT-0008, BR-PLAT-0009, BR-PLAT-0010, BR-PLAT-0011, BR-PLAT-0012, BR-RPT-0001, BR-STORE-0001, BR-STORE-0002, BR-TEA-0001, BR-TEA-0002, BR-TEA-0003, BR-TIM-0001, BR-TIM-0002, BR-TIM-0003, BR-TIM-0004, BR-TIM-0005, BR-TIM-0006, BR-WRK-0001, BR-WRK-0002
