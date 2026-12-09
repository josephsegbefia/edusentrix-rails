# ED2 — Shared capability matrix

**Status:** ED2-04-H3-R  
**Code:** `Capabilities::Matrix`, `Capabilities::Resolver`  
**Extends:** `Authorization::Gate`, `Entitlements::Gate`, `Solutions::Catalogue`, `Navigation::Registry`, `Institutions::Experience`

Navigation items remain Core unless a future solution-specific sidebar entry sets `solution_key`. Solution **operate** capabilities continue to live in this matrix / Resolver — not a competing registry. Adaptive institution chrome (Organisation / Schools / School profile / Campuses) is presentation-only via `Institutions::Experience` and never replaces Gate checks.

## Distinctions (non-interchangeable)

| Concept | Meaning |
|---|---|
| Core capability | Shared institutional foundation available without a commercial solution |
| Commercial entitlement | Institution may use a paid solution |
| User permission | Actor may perform an action |
| Institutional / resource scope | Organisation, school, campus, or resource ownership boundary |
| Implementation status | Whether EduSentrix has shipped the module |
| Onboarding interest | Preference signal only — never a subscription |
| Setup readiness | Required records exist for the workflow |

Missing setup must guide the user toward configuration — not claim a missing subscription. Entitlement must not override missing permission or unimplemented functionality.

## Matrix summary

| Capability key | Domain | Solution | Permission | Readiness |
|---|---|---|---|---|
| `core.students.manage` | core | — | `people.students.manage` | — |
| `core.students.import` | core | — | `imports.run` | — |
| `core.students.export` | core | — | `exports.run` | — |
| `core.staff.manage` | core | — | `people.staff.manage` | — |
| `core.guardians.manage` | core | — | `people.guardians.manage` | — |
| `core.academic_structure.manage` | core | — | `academics.structure.manage` | active academic year |
| `core.classes.ready` | core | — | `academics.structure.manage` | current-year classes |
| `core.offerings.ready` | core | — | `academics.structure.manage` | current-year offerings |
| `timetable.operate` | timetable | timetable | `timetable.draft.manage` | current-year classes |
| `finance.operate` | finance | finance | `finance.invoices.manage` | active students |
| `academics.operate` | academics | academics | `academics.marks.enter` | current-year offerings |
| `connect.operate` | connect | connect | `connect.send` | — |
| `admissions.operate` | admissions | admissions | `admissions.review` | — |
| `attendance.operate` | attendance | attendance | `attendance.mark` | current-year classes |
| `teaching.operate` | teaching | teaching | `academics.structure.manage` | current-year offerings |
| `workforce.operate` | workforce | workforce | `people.staff.manage` | active staff |
| `library.operate` | library | library | `people.students.manage` | active students |
| `commerce.operate` | commerce | commerce | `school.settings.manage` | — |
| `learn.operate` | learn | learn | — | — |
| `intelligence.operate` | intelligence | intelligence | — | — |

## Shared-record guidance by solution

Retains the boundary in `ED2_SHARED_INSTITUTIONAL_RECORDS.md`. Basic authorized institutional-record management remains Core; solutions unlock advanced operations.

## Finance shared-record dependencies (future)

Country-aware financial accounts (bank, mobile money, cash), settlement destinations, verification, reconciliation, and sensitive financial authority remain ED2-06/solution work. Shared dependencies: students/payers, explicit financial-responsibility relationships, country/currency configuration. H3 does not implement live settlement.

## Commercial packaging

Pricing, free-plan quotas, and marketplace purchase UX remain **ED2-06**. This matrix does not invent them.
