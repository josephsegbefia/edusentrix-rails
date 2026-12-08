# ED2 — Product and independently adoptable solutions

**Status:** Proposed architecture for ED2-00-M review · **Authority:** Master spec D-001–D-010  
**References:** ED2-00A feature matrix · ED2-00B rules · MOD-01–05

## 1. Ecosystem

| Surface | Role |
|---|---|
| EduSentrix Web | Primary school operations UI (Hotwire) |
| Konect | Mobile ops/family client (Expo) |
| EduSentrix Learn | Distinct student learning mobile product |
| Appsentrix Platform Ops | Audited operator console (separate authorization plane) |

No forced app install for web/email/SMS school or parent participation.

## 2. Core (S-00) — always foundation, not a paid “ERP tax”

**Purpose:** Shared identity, tenancy, people, periods, entitlements, audit, localization, imports, settings.  
**Standalone value:** Enables any single paid solution with minimal setup.  
**Personas:** All school personas + platform ops.  
**Included:** Organisation/school/campus records; identities & memberships; students/staff/guardians as business records; academic periods; subject/class reference data *as needed by active solutions*; invitations (SMS); entitlements enforcement; audit; country/curriculum packs; Solutions Centre shell.  
**Must not force:** Full finance setup, guardian CRM, timetable rooms, or Learn seats when irrelevant.  
**Deactivation:** Core is not deactivated; schools may leave platform under retention/export policy (OPEN).

## 3. Solution catalog

For each solution: **standalone value**, **mandatory deps**, **optional integrations**, **activation**, **deactivation**, **release**.

### S-01 Timetable (P1)

- **Value:** Publish conflict-free schedules for teachers/classes/rooms.  
- **Personas:** Admin, teacher, student (read), parent (read optional).  
- **Mandatory shared records:** School, periods/day grid, classes, teachers, subjects/offerings. **Not** finance, admissions, guardians.  
- **Optional:** Attendance session linkage; Connect notifications on publish.  
- **Activation:** Day schedule + classes/teachers/subjects; conflict engine ready.  
- **Deactivation:** Preserve versions/history; read-only published optional.  
- **Mobile:** Konect teacher/admin views; student/parent read.  
- **Initial:** Draft/validate/publish/version; teacher/class conflicts; manual edit; export.  
- **Expansion:** Advanced solver (O-11), room conflicts completeness, substitutions.  
- **Acceptance:** Cannot publish with hard conflicts; Timetable-only school never enters fee wizard.

### S-02 Finance (P1)

- **Value:** Collect and reconcile school fees with integrity.  
- **Personas:** Owner, bursar/accountant/cashier, admin, parent (pay/view).  
- **Mandatory:** Students (as payees), fee structures; payor/guardian *when parent pay enabled*.  
- **Not required:** Timetable, Learn, Teaching.  
- **Optional:** Admissions fee items; Library fines; Connect reminders.  
- **Initial:** Structures, invoices, installments, allocations, credits, cash, Paystack-class adapters, reconciliation, expenses basics, receipts.  
- **Not assumed:** Full double-entry GL/payroll.  
- **Acceptance:** Idempotent provider posting; no double allocation; currency-safe math.

### S-03 Connect (P1)

- **Value:** Reliable school↔family messaging (email/SMS/in-app).  
- **Mandatory:** Authorized participants (staff and/or guardians).  
- **Baseline invitations/OTP SMS are Core/P0**, not Connect-gated (MOD-05).  
- **Initial:** Shared inbox, bidirectional email, templates, deliveries, preferences.  
- **Expansion:** WhatsApp, advanced automation.

### S-04 Attendance (P1)

- **Value:** Capture student/staff attendance without buying Timetable.  
- **Mandatory:** Rosters (classes/students and/or staff).  
- **Optional:** Timetable sessions; Connect notify; Academics snapshots.  
- **Acceptance:** Works with homeroom/period rules without published timetable.

### S-05 Admissions (P1)

- **Value:** Applications → offer → enrollment.  
- **Mandatory:** School profile; public apply surface.  
- **Optional:** Finance for application fees.  
- **Acceptance:** Public apply without mobile app.

### S-06 Academics (P1 basic / P2 advanced exams)

- **Value:** Assess, report, progress students.  
- **Mandatory:** Periods, classes, subjects, grading policy.  
- **Optional:** Attendance snapshots; Timetable; Connect release notices.  
- **Canonical calc proposal:** P-ACA-001 (assessment-engine) — **pending approval**.  
- **Acceptance:** Released report cards immutable except governed correction path.

### S-07 Teaching (P2)

- Schemes, lesson notes, coverage, resources; AI drafts optional (S-12).  
- Deps: Core academic reference data.

### S-08 Workforce (P2)

- Staff records expansion, duties, delegations; payroll out of initial scope.

### S-09 Library (P2) · S-10 Commerce (P2)

- Catalog/loans; store/supplies. Optional Finance for fines/payments.

### S-11 Learn (API/identity P0; expansion P2)

- Distinct learning product; seats/entitlements; guardian mediation.  
- Independent learners = **PROPOSED** (O-08), not approved requirement.

### S-12 Intelligence (interfaces P0; features P2)

- Leo assistive only; never autonomous grades/fees/permissions/payouts.

## 4. Uncategorized V1 capabilities — proposed homes

| Capability | Proposed home | Notes |
|---|---|---|
| Video meetings | Optional Connect/Core add-on or defer | Feature-keyed; not P0 |
| Community polls | Connect expansion or defer | Owner disposition |
| Fundraising | Finance-adjacent expansion or defer | Owner disposition |
| Demo sandboxes / proposals | Platform Ops | Keep |
| Academic calendar events | Core reference (+ Timetable consume) | Consolidate |

## 5. Dependency graph (acyclic)

```
Platform Ops ──audited──► Core
Core ◄── required ── S-01..S-12 (each may require only a Core subset)
S-02 ─optional─► S-05, S-09, S-10
S-06 ─optional─► S-04
S-07 ─optional─► S-06 / S-12
S-11 ─optional─► S-06 content alignment; seats via Commercial
S-12 ─optional assist──► many (never ownership of records)
```

**Forbidden:** Finance requiring Timetable; Timetable requiring Finance; Connect purchase for SMS invites.

## 6. Activation / deactivation

- Server-side entitlement checks on web, API, jobs, exports, realtime subscriptions.  
- Unknown feature keys rejected.  
- Activation after commercial checks (ED2-06).  
- Deactivation preserves data; define read/export/retention explicitly; no accidental destroy.

## 7. Acceptance themes for first pilots

Timetable-only school; Finance-only school; Connect-only messaging school; SMS invite + phone OTP; inbound email round-trip; no cross-tenant leakage.

## 6. Conflict log (explicit)

| Conflict | Resolution proposed (not auto-approved) |
|---|---|
| V1 `billing_owner` vs D-003 School Owner | P-001 dual mapping |
| Dual academics engines | P-ACA-001 assessment-engine canonical |
| Soft-open subscription enforcement | P-COMCL-001 fail-closed |
| Ghana embedded defaults vs D-002 | Country/curriculum packs |
| SSE/polling vs D-010 | P-RT-001 outbox realtime |
| Refunds unknown vs complete finance | Keep R-32 visible; no invented policy |
| Email invites in V1 vs D-004 SMS | SMS-first; email not sign-in id |

## 7. Traceability

Features → solutions: feature matrix + `ED2-00C_FEATURE_DISPOSITION_REGISTER.csv`.  
Rules → domains: business rule CSV.  
Requirements → specs: `ED2-00C_REQUIREMENTS_TRACEABILITY.csv`.
