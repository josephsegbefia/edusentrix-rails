# ED2 — Shared domain invariants

**Status:** ED2-04-H3  
**Enforcement:** domain services + PostgreSQL composite FKs (validated) + `Authorization::ResourceScope`

## Institutional ancestry

1. Every school-scoped operational row must match its school’s `organisation_id`.
2. Campus rows must match school and organisation ancestry.
3. Enrolments must reference student, campus, and academic year in the same school.
4. Class placements must reference enrolment and class section in the same school.
5. Subject offerings and teaching assignments must reference an academic year in the same school.
6. Guardian relationships must reference guardian and student in the same school.

Composite foreign keys (validated in ED2-04-H3) encode these invariants. Preflight: `bin/rails ed2:h3:integrity_preflight`.

## Authorization and resource scope

1. `Authorization::Gate` decides permission + entitlement + membership coverage.
2. `Authorization::ResourceScope` decides which rows are visible/mutable.
3. Campus restriction applies **only** when `membership.scope_type == "campus"`.
4. UI “current campus” defaults for school/org memberships are not a security boundary.
5. Directory filters, exports, counts, form collections, and detail lookups must use the same scope.

## Draft / wizard security

1. Registration drafts are bound to actor + organisation + school.
2. Idempotency keys alone are insufficient for cross-actor retrieval.
3. Drafts expire; completed steps are ledgered; placement changes invalidate dependent steps.
4. Final submission revalidates relationships, locks the draft, and is idempotent.

## Academic structure

1. Ordinary academic-year attribute updates cannot change lifecycle status — use `AcademicYearLifecycle`.
2. Activating a year may archive other active years only through the lifecycle service (explicit path).
3. Subject offerings that assign to classes must filter classes by the target academic year.
4. Class-teacher FK and `TeachingAssignment` (`assignment_role: class_teacher`) stay in sync via `TeachingAssigner.sync_class_teacher!`.
5. Setup readiness for subjects requires active offerings on the current year — not merely a subject catalogue row.

## People / enrolment

1. `Student#current_enrolment` and `#current_class_placement` never fall back to historical rows.
2. Basic student identity may exist without academic placement (`placed?` false).
3. Placement, when requested, requires compatible campus, year, and class.
4. Staff invitations issued from a staff profile bind `invitations.target_staff_member_id` and link `staff_members.user_id` on accept.
5. Matching phone/email alone never auto-links staff identity.

## Bulk operations

1. `imports.run` and `exports.run` are distinct from ordinary manage permissions.
2. Import preview must not mutate operational records; confirmation is explicit.
3. Exports use the same resource scope as the directory.
