# ED2 — Academic and people lifecycle specification

**Status:** ED2-04-H3 canonical behaviour  
**UI rule:** Preserve owner premium wizards and directory chrome; improve backend honesty.

## 1. Academic year lifecycle

Persisted statuses remain: `draft`, `active`, `archived`.

| Transition | Service | Notes |
|---|---|---|
| create → draft | `Academics::YearCreator` | Default |
| draft → active | `AcademicYearLifecycle#activate!` | May archive other active years when `archive_others: true` |
| active → archived | `AcademicYearLifecycle#archive!` | Explicit |
| archived → draft | `AcademicYearLifecycle#reopen_draft!` | Explicit reopen |

Ordinary update forms cannot set `status`. Period containment and overlap remain validated by `PeriodPlanner` / period services.

**Owner decision retained:** “Current” designation is represented by `status: active` (one active year per school when activation archives others). Separate `current` flag not introduced in H3.

**Holidays / non-contiguous periods:** supported; periods need not fill the year continuously.

## 2. Rollover / structure copy

`YearCreator#duplicate_structure!` copies period layout with scaled dates into a new draft year. Copy of classes, offerings, and teacher assignments remains a reviewed future workflow — inactive staff must not be copied silently. Student promotion is a separate lifecycle (not implemented in H3).

## 3. Curriculum vs country

Country of operation ≠ curriculum framework. `Localization::EducationPacks` remain optional country **reference** helpers — never a claim that every school in a country follows the same curriculum. International curriculum support is not claimed. Custom levels and subjects remain school-owned. Subject recommendations should map to curriculum levels when mappings exist; otherwise manual configuration is required.

**Supported reference packs (H3-R):** `GH`, `NG` only.  
**Unsupported countries:** no fabricated curriculum content; UI must state that schools configure subjects/levels manually (`Localization::EducationPacks.curriculum_note_for` / `UNSUPPORTED_NOTE`).

## 4. Student lifecycle

| Operation | Behaviour in H3 |
|---|---|
| Register identity | Allowed without placement |
| Enrol | Creates active enrolment for year + campus |
| Place in class | Current `ClassPlacement` |
| Transfer / withdraw / graduate / archive | Preserve historical rows; destructive rewrite forbidden |
| Promotion | Documented boundary — unavailable until policy settled |

Current vs historical: only `status: active` enrolments and `status: current` placements are “current”.

## 5. Guardian relationships

Existing fields remain authoritative:

- `relationship_type`
- `legal_guardian`
- `emergency_contact`
- `financial_responsibility`
- `portal_access_authorized`

No inference of legal/financial responsibility from relationship type alone. Portal access requires explicit authorization. Guardian picker is searchable/paginated (`guardian_search`).

## 6. Staff identity vs access

| Concept | Source |
|---|---|
| Professional profile | `StaffMember` |
| Authenticated identity | `User` via `staff_members.user_id` |
| Application access | `Membership` + roles |
| Invitation pending | `Invitation` with optional `target_staff_member_id` |

Employment status and account-access status remain distinct.
