# ED2-00-M — Architecture acceptance report

**Date:** 2026-12-08
**Checkpoint:** ED2-00-M Discovery acceptance
**Owner decision:** All architecture decision groups **A–H** approved with stated conditions and implementation gates.
**Discovery phase:** **CLOSED**

## 1. Scope of acceptance

Owner approved the ED2-00 architecture decision pack directions without rejecting any group. Approvals preserve original proposal meanings and do **not** convert gated implementation details into completed work.

## 2. Group approvals (summary)

| Group | Decisions | Status | Key conditions / gates |
|---|---|---|---|
| **A** Identity & ownership | P-001, P-IAM-001, O-02, O-03 | **Approved** | SMS invite + phone OTP mandatory; O-02 provider/recovery/child identity gated by ED2-03 PoC; SoD preserved |
| **B** Academics | P-ACA-001 | **Approved** | Legacy gradebook migration, history preservation, golden calc tests mandatory |
| **C** Platform & commercial | P-RT-001, P-COMCL-001, O-07 | **Approved** | O-07 = lifecycle only; prices/trials/grace still OPEN |
| **D** Replacements & deferrals | P-002, BR-IAM-0023, P-003, 18 dispositions | **Approved** | P-002 subject to dependency verification; no V1 code deletion; no silent feature removal; prod dev-teacher bypass prohibited |
| **E** Outstanding | O-01, O-04–O-06, O-08–O-09, O-11–O-12 | **Gates preserved** | Not finalized as implementation details; refund/reversal semantics remain Finance gate (R-32) |
| **F** Hosting | Hetzner direction, P-HOST-001–005 | **Approved** | Coolify preferred subject to staging PoC; Kamal retained until validation; no provisioning now; RPO/RTO measurable before SLAs |
| **G** Learn independence | Independent learners without school membership | **Approved architectural accommodation** | Not consumer launch; age/guardian/privacy/mobile compatibility remain gates |
| **H** Design Studio | ED2-01 authorized | **Approved** | No business-domain implementation |

## 3. Disposition verification (18 previously unmapped features)

Source: `docs/discovery/ED2-00C_FEATURE_DISPOSITION_REGISTER.csv`

| Feature ID | Disposition | V2 home | Verification |
|---|---|---|---|
| V1-F-0002 | keep | S-00 Core | Record present; accepted |
| V1-F-0003 | keep | S-00 Core | Record present; accepted |
| V1-F-0004 | keep | S-00 Core | Record present; accepted |
| V1-F-0005 | keep | S-00 Core | Record present; accepted |
| V1-F-0007 | keep | S-00 Core | Record present; accepted |
| V1-F-0016 | improve | S-02 Finance | Record present; accepted |
| V1-F-0102 | keep | S-01 Timetable | Record present; accepted |
| V1-F-0201 | keep | S-02 Finance | Record present; accepted |
| V1-F-0212 | consolidate | S-02 Finance | Record present; accepted |
| V1-F-0305 | consolidate | S-03 Connect | Record present; accepted |
| V1-F-0306 | keep | S-03 Connect | Record present; accepted |
| V1-F-0403 | keep | S-04 Attendance | Record present; accepted |
| V1-F-0503 | defer | S-05 Admissions | Record present; accepted |
| V1-F-0704 | consolidate | S-07 / S-11 | Record present; accepted — boundaries clarify in later phases |
| V1-F-0902 | defer | S-09 Library | Record present; accepted |
| V1-F-1104 | keep | S-11 Learn | Record present; accepted |
| V1-F-1506 | improve | Cross-cutting UX | Record present; accepted — Design Studio loading |
| V1-F-1606 | consolidate | S-00 Core | Record present; accepted |

**Count:** 18/18 disposition records verified. **Material ED2-01 blockers from dispositions:** none.

Related Group D items: V1-F-1601–1603 deferred (P-003); V1-F-1607/1608 replacement path approved (P-002) with dependency verification — **V1 source untouched**.

## 4. Explicitly not closed into implementation

O-01 pin confirmation · O-04 market readiness · O-05 email · O-06 payments/accounting · O-08 mobile repos · O-09 supporting brand assets beyond approved palette/primary · O-11 advanced scheduling/exams · O-12 migration ops · refund/reversal semantics · pricing/trial durations · infrastructure provisioning · Learn consumer launch.

## 5. Discovery closure

| Checkpoint | Status |
|---|---|
| ED2-00A | CLOSED |
| ED2-00B | CLOSED |
| ED2-00C | CLOSED (accepted via 00-M) |
| **ED2-00-M** | **CLOSED** |
| ED2-00 discovery phase | **CLOSED** |
| **ED2-01A** | **AUTHORIZED** |

## 6. Authorization for next work

ED2-01A Design System Foundation may begin. Business-domain implementation and ED2-02 remain **unauthorized**.
