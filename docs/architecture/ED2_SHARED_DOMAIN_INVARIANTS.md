# ED2 — Shared domain invariants

**Status:** ED2-04-H4  
**Enforcement:** domain services + PostgreSQL composite FKs (validated) + `Authorization::ResourceScope` + `Gate` applicable_scopes

## Institutional ancestry

1. Every school-scoped operational row must match its school’s `organisation_id`.
2. Campus rows must match school and organisation ancestry.
3. Enrolments must reference student, campus, and academic year in the same school.
4. Class placements must reference enrolment and class section in the same school.
5. Subject offerings and teaching assignments must reference an academic year in the same school.
6. Guardian relationships must reference guardian and student in the same school.

Composite foreign keys (validated in ED2-04-H3/H4) encode these invariants. Preflight: `bin/rails ed2:h4:integrity_preflight`.

### Shared definitions vs campus-owned records

- **Shared (school-visible):** education levels, subject catalogue, academic years/periods.
- **Campus-owned (ResourceScope when membership is campus-scoped):** students/enrolments/placements, class sections, campus CRUD, campus-bound staff ops, teaching assignments tied to campus classes.

## Authorization and resource scope

1. `Authorization::Gate` decides permission + entitlement + membership coverage **and** `applicable_scopes`.
2. `Authorization::ResourceScope` decides which rows are visible/mutable.
3. Campus restriction applies **only** when `membership.scope_type == "campus"`.
4. UI “current campus” defaults for school/org memberships are not a security boundary.
5. Directory filters, exports, counts, form collections, and detail lookups must use the same scope.
6. Entitlement never overrides missing permission or resource scope.

## Draft / wizard security

1. Registration drafts are bound to actor + organisation + school (+ revision).
2. Idempotency keys alone are insufficient for cross-actor retrieval.
3. Drafts expire; completed steps are ledgered; placement changes invalidate dependent steps.
4. Final submission locks the draft, rechecks Gate, revalidates relationships, and is idempotent.

## Academic structure

1. Ordinary academic-year attribute updates cannot change lifecycle status — use `AcademicYearLifecycle`.
2. Activating a year may archive other active years only through the lifecycle service (explicit path).
3. Subject offerings that assign to classes must filter classes by the target academic year.
4. Class-teacher FK and `TeachingAssignment` (`assignment_role: class_teacher`) stay in sync via `TeachingAssigner.sync_class_teacher!`.
5. Setup readiness for subjects requires active offerings on the current year — not merely a subject catalogue row.
6. Period create/update must validate the full year period set (containment, non-overlap; holiday gaps allowed).
7. Subject offering class picks must filter by target academic year and selected education levels (same rules as `SubjectOfferingsSetup`).
8. **Product-open:** grade-level offerings inheriting down to class-level offerings and override semantics are not finalized; services prevent cross-year / cross-level mismatches only.

## People / enrolment

1. `Student#current_enrolment` and `#current_class_placement` never fall back to historical rows.
2. Basic student identity may exist without academic placement (`placed?` false).
3. Placement, when requested, requires compatible campus, year, and class.
4. Enrolment lifecycle mutations use `People::StudentEnrolmentManager` (history-preserving).
5. Guardian link/create/update/archive use `People::GuardianRelationshipManager`.
6. Staff invitations issued from a staff profile bind `invitations.target_staff_member_id` and link `staff_members.user_id` on accept.
7. Matching phone/email alone never auto-links staff identity.
8. Student promotion is unavailable until product policy is settled.

## Bulk operations

1. `imports.run` and `exports.run` are distinct from ordinary manage permissions.
2. Import preview must not mutate operational records; confirmation references a durable `ImportReview` (digest-bound, all-or-nothing by default).
3. Exports use the same resource scope as the directory and `Exports::SafeCsv` formula neutralization.
4. Active Storage attachments for UUID models require string `active_storage_attachments.record_id`.
