# ED2 Identity and Authorization Foundation Specification

**Checkpoint:** ED2-02C  
**Auth UX (OTP/SMS):** ED2-03 implemented locally — see `ED2_IDENTITY_AND_AUTHENTICATION_SPEC.md` and `ED2-03_CONSOLIDATED_COMPLETION_REPORT.md`.

## Identity (`User`)

- Global platform identity (UUID), independent of school membership
- Optional `primary_email`, optional `primary_phone_e164` (E.164 check constraint)
- Verified timestamps require corresponding contact values
- Lifecycle: `active | suspended | archived`
- `platform_operator` flag for Appsentrix platform plane (not a school role)

Unverified contacts are never treated as verified. No automatic identity merge.

## Memberships

Scope types: `organisation` | `school` | `campus`  
Statuses: `active` | `invited` | `suspended` | `revoked`

Partial unique indexes prevent duplicate scopes under concurrency.  
Composite FKs prevent cross-organisation school/campus memberships.

## Roles

Membership role keys (DB-constrained):

`organisation_owner`, `school_owner`, `school_administrator`, `bursar`, `teacher`, `admissions_officer`, `librarian`, `general_staff`, `parent_guardian`, `student`, `independent_learner`

Platform admin is **not** a membership role — uses `platform_operator`.

School owner ≠ bursar; owner does not silently receive every finance privilege beyond the preset catalogue.

## Permissions

Canonical catalogue: `Authorization::PermissionCatalogue` (`domain.action` keys).  
Unknown permissions fail closed (`Authorization::UnknownPermission`).

Resolution order:

1. Actor present and active  
2. Platform vs institutional context  
3. Active membership + institutional lifecycle  
4. Membership covers school/campus scope  
5. Union of role preset permissions  
6. Apply explicit grants, then revokes (`permission_overrides`)  
7. `Entitlements::Gate` — commercial solution domains fail closed without active entitlement

## Entitlements boundary

`solution_entitlements` table (minimal): organisation (+ optional school), `solution_key`, status.  
Separate from RBAC. Marketing enquiries never create entitlements, organisations, or users.

## Authorization interface

`Authorization::Gate` — `allow?` / `authorize!` / `effective_permissions` / `decide`.

## Audit / realtime integration boundaries

Durable audit (`Audit::Recorder` / `audit_events`) and transactional outbox/realtime (ED2-02D–F) are implemented.  
Jobs re-establish trusted context via `Tasks::ExecutionContext` (do not serialize `Current`).  
Session revocation / OTP / invitations: **implemented in ED2-03** (awaiting owner acceptance).
