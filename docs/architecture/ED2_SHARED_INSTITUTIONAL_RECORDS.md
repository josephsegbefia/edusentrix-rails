# ED2 — Shared institutional record boundary

**Status:** Documented in ED2-04A–E · **Implemented UX + schema:** ED2-04F–G  
**Rule:** Solutions share Core records. Do not duplicate students, teachers, guardians, classes, subjects or academic periods inside solution schemas.

## 1. Principle

A school may adopt a single paid solution. Core provides the minimum shared people and structure records that solution needs — without requiring subscription to Workforce, Academics, or other paid modules merely to hold reference data.

| Concept | Guidance |
|---|---|
| Onboarding interest | Preference signal only — never a subscription |
| Implementation status | Whether EduSentrix has shipped the module |
| Entitlement | Commercial/active access for an institution |
| Feature availability | Entitlement **and** implemented module **and** user permission |

## 2. Minimum shared records by solution

| Solution | Mandatory shared records | Must **not** require |
|---|---|---|
| **Timetable** | Teachers (staff), classes, subjects/offerings, academic periods / day grid | Finance, Admissions, guardians, Learn |
| **Finance** | Students (as payees), institutional financial setup; payor/guardian when parent pay enabled | Timetable, Academics, Learn, Teaching |
| **Attendance** | Students and/or staff, class/roster relationships | Timetable subscription (optional session link) |
| **Admissions** | School profile; applicants → students on enrollment | Finance (optional for fees) |
| **Academics** | Periods, classes, subjects, grading policy, students | Timetable, Attendance (optional) |
| **Connect** | Authorized staff and/or guardians | Buying Connect for Core OTP/invite SMS |
| **Teaching** | Classes, subjects, academic periods | Intelligence |
| **Workforce** | Expanded staff records | Payroll (out of initial scope) |
| **Library** | Students/staff as borrowers | Finance (optional fines) |
| **Commerce** | Institutional catalogue items | Finance (optional payments) |
| **Learn** | Learner identity / seats | Forced school membership for independent learners (architecture only) |
| **Intelligence** | Uses existing authorized data surfaces | Being a prerequisite for Core ops |

## 3. Explicit non-requirements

- A Timetable-only school must not be forced through fee setup or Workforce purchase to create teacher records.
- A Finance-only school must not require Academics to maintain student/payer references.
- Classes and student references used by Finance or Attendance are Core structure — not Academics entitlement gates.
- Full shared People and academic management UX is delivered in **ED2-04F–G** (see consolidated report).

## 4. ED2-04F–G implementation boundary

Core now owns authoritative shared tables and workspace workflows for academic structure and people/enrolment. Timetable/Finance/Attendance engines remain solution-scoped and must consume these records without duplication.

## 5. Prior ED2-04A–E note

A–E documented the boundary and entitlement-aware navigation before People/structure CRUD existed.
