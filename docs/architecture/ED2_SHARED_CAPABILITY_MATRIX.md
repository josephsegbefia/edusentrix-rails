# ED2 — Shared capability matrix

**Status:** ED2-07B+ RESET (previous Core school-day capabilities removed; persona Core teaching/family; Timetable configure workspace; Connect operate remains solution-gated)  
**Code:** `Capabilities::Matrix`, `Capabilities::Resolver`, `Workspace::Persona`, `Teaching::AssignmentScope`, `Family::AccessPolicy`, `Timetable::Access`  
**Extends:** `Authorization::Gate`, `Entitlements::Gate`, `Solutions::Catalogue`, `Navigation::Registry`, `Institutions::Experience`, `Communications::Operations`  
**Persona matrix:** `docs/specs/ED2_PERSONA_ACCESS_AND_CAPABILITY_MATRIX.md`  
**School day:** previous designer specs superseded by ED2-07B+ RESET — see `docs/reports/ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`


Operational commercial solutions open through context-aware workspaces (`Navigation::WorkspaceCatalogue` — see `ED2_CONTEXT_AWARE_WORKSPACES.md`). Core retains marketplace and Billing discovery; solution sidebars are route-derived and must not duplicate unfinished modules. Solution **operate** capabilities continue to live in this matrix / Resolver — not a competing registry. Adaptive institution chrome (Organisation / Schools / School profile / Campuses) is presentation-only via `Institutions::Experience` and never replaces Gate checks.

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

### Resolver outputs (`Capabilities::Resolver::Decision`)

H4-D keeps these axes explicit (none are interchangeable):

| Field | Meaning |
|---|---|
| `implemented` | Solution module shipped in this release (`Solutions::Catalogue`) |
| `entitled` | Institution has active entitlement (`Entitlements::Gate`) |
| `authorized` / `permitted` | Actor has the matrix permission (`Authorization::Gate`) |
| `prerequisites_met` / `ready` | Institutional records required for this capability exist |
| `prerequisites` | Planned prerequisite labels from the catalogue when setup is incomplete (stubs — not fabricated “ready”) |
| `operation_available` / `allowed` | All of the above are true; UI may offer the operation |

`operation_available` must be **false** when a solution is planned (`implemented: false`) even if interests were saved. Core-only schools are **not** forced through unrelated academic structure for solutions that only need students (Finance) or contacts (Connect). Pricing, quotas and marketplace purchase UX are delivered in **ED2-06** as draft/unpublished infrastructure — purchasable checkout requires implementation readiness **and** published commercial status.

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
| `core.communications.history` | core | — | `communications.history.read` | school context |
| `core.communications.preferences` | core | — | `communications.preferences.manage` | school context |
| `core.teaching.assignments` | core | — | `teaching.assignments.read` | linked staff + assignments |
| `core.teaching.roster` | core | — | `teaching.roster.read` | assigned class placements only |
| `core.family.children` | core | — | `family.children.read` | verified portal_access_authorized relationships |
| `timetable.operate` | timetable | timetable | `timetable.draft.manage` | current-year classes |
| `timetable.configure` | timetable | timetable | `timetable.configure` | academic year + classes (students not required); 07B workspace; school-day foundation pending redesign after RESET |
| `timetable.generate` | timetable | timetable | `timetable.generate` | blocked until new school-day foundation; snapshot schema now `ed2-07b.3` (historical `ed2-07bp.*` snapshots retained) |

| `finance.operate` | finance | finance | `finance.invoices.manage` | active students |
| `academics.operate` | academics | academics | `academics.marks.enter` | current-year offerings |
| `connect.operate` | connect | connect | `connect.send` | staff + guardian contacts |
| `admissions.operate` | admissions | admissions | `admissions.review` | — |
| `attendance.operate` | attendance | attendance | `attendance.mark` | students + staff + current-year classes |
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

Pricing, free-plan quotas, and marketplace purchase UX: **ED2-06 infrastructure present**; free-plan quotas and Ghana list prices remain **PROPOSED / unpublished**. This matrix does not activate them.
