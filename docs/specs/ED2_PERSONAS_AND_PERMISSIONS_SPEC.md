# ED2 — Personas, permissions, and institutional hierarchy

**Status:** Proposed (O-03 pending) · **Preserves:** D-003, TEN-01/02, IAM-04

## 1. Institutional hierarchy (TEN-01)

```
Organisation (owner / governing body)
  └── School (operational tenant)
        └── Campus/Branch (optional)
```

- Single-school organisations stay simple (implicit org or 1:1).  
- Global **Identity** ≠ school **Membership** ≠ business **Person records** (Student/Staff/Guardian).  
- Platform Ops is a **separate tenancy plane**, never a school role.

## 2. Personas

| Persona | Primary goals | Default home |
|---|---|---|
| Appsentrix platform admin | Institutions, billing, support, health, sales/demo | `/platform` |
| Organisation owner | Multi-school performance, budgets, subscriptions | Org dashboard |
| **School owner** | Enrolment/finance oversight, approvals, subscriptions | Owner workspace |
| School administrator / headteacher | People, academics ops, inbox, config | School ops |
| Bursar / accountant / cashier | Invoicing, collections, reconciliation, cash | Finance workspace |
| Teacher (+ dept head preset) | Classes, attendance, marks, lessons, comms | Teacher today |
| Admissions officer | Cycles, applications, offers | Admissions |
| Librarian | Catalog, loans | Library |
| General staff | Preset-limited duties | Scoped |
| Parent/guardian | Linked children: fees, results, attendance, messages | Parent |
| Student | Age-appropriate academics/learning | Student / Learn |
| Independent learner (**PROPOSED**) | Learn without school customer | Learn only — needs approval |

**V1 gap:** `billing_owner` ≠ School Owner. **P-001** proposes Owner + separate billing authorities.

## 3. Authorization layers (must not collapse)

1. **Identity** — verified phone (E.164); email optional communication.  
2. **Membership** — identity ↔ school/org with status active|invited|suspended.  
3. **Role presets** — starter permission bundles.  
4. **Granular permissions** — plain-English keys; grants/revokes.  
5. **Entitlements** — commercial module flags (fail-closed).  
6. **Record-level** — e.g. teacher only assigned classes; parent only linked wards.  
7. **Delegation** — time-bounded extra grants; not “fake roles” that bypass audit.

Hiding a menu is **not** authorization.

## 4. Default permission matrix (summary)

Legend: F=full · M=manage · W=write · R=read · A=approve · —=none · S=scoped

| Capability | Owner | Admin | Bursar | Teacher | Parent | Student | Platform |
|---|---|---|---|---|---|---|---|
| Org/school settings | M | M | R* | — | — | — | Support* |
| People (students/staff) | R | M | R fees | S | wards | self | Support* |
| Invitations SMS | M | M | — | — | — | — | — |
| Finance post | A sens. | M/A | M | — | pay | — | — |
| Finance payout change | A | — | propose | — | — | — | A* |
| Timetable publish | A/M | M | — | R/S | R | R | — |
| Marks entry | — | A | — | W/S | R released | R released | — |
| Report release | A/M | A | — | — | R | R | — |
| Connect inbox | M | M | S dept | S | S | limited | — |
| Attendance | R | M | — | W/S | R wards | R self | — |
| Learn manage | M | M | — | S | credentials | learn app | M |
| Entitlements/billing | M | R | R | — | — | — | M |
| Cross-tenant | — | — | — | — | — | — | Controlled |

\*Payment-setup fields only for narrow billing roles; platform support always audited.

**Separation of duties (Finance):** maker ≠ checker for expenses/payouts/sensitive adjustments where configured.

## 5. Switching and revocation

- Multi-school memberships; explicit **active school/org context**.  
- Persona switch clears unauthorized caches and resubscribes realtime channels.  
- Suspend membership / revoke permissions → server-effective immediately; terminate sessions & cable subscriptions as needed.  
- Parent–child: Guardian relationship authority; inbound email address alone insufficient.

## 6. Privileged operations (step-up)

Require stronger passwordless step-up (passkey or reviewed factor — O-02): payout destination change, mass permission grant, data export, irreversible financial reversal, platform support access.

## 7. Audit

All membership, permission, entitlement, financial, and support-access changes audited with actor, tenant, before/after, correlation id.

## 8. Detailed permission catalog (granular keys — proposed)

Format: `domain.action` (plain English labels in UI).

**Core:** `school.settings.manage` · `people.students.manage` · `people.staff.manage` · `people.guardians.manage` · `invitations.sms.manage` · `imports.run` · `audit.read`  
**Finance:** `finance.invoices.manage` · `finance.payments.collect` · `finance.allocations.manage` · `finance.credits.manage` · `finance.expenses.propose` · `finance.expenses.approve` · `finance.payouts.propose` · `finance.payouts.approve` · `finance.reports.read`  
**Academics:** `academics.marks.enter` · `academics.reports.approve` · `academics.reports.release` · `academics.policies.manage`  
**Timetable:** `timetable.draft.manage` · `timetable.publish` · `timetable.read`  
**Connect:** `connect.inbox.manage` · `connect.inbox.assign` · `connect.send`  
**Attendance:** `attendance.mark` · `attendance.correct` · `attendance.read`  
**Admissions:** `admissions.review` · `admissions.offer`  
**Commercial:** `billing.entitlements.manage` · `billing.subscription.read`  
**Platform:** `platform.support.access` · `platform.institutions.manage`

Individual grants/revokes overlay presets; all changes audited. Entitlement checks are separate and fail-closed.

## 9. Acceptance

Two schools cannot read each other’s records; teacher cannot post other class marks; parent cannot see unlinked child; suspended user loses API/cable access without refresh reliance.
