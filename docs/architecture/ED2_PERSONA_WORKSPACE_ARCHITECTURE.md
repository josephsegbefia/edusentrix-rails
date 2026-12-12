# ED2 Persona Workspace Architecture

**Checkpoint:** ED2-07P  
**Status:** Implemented foundation (local)

## Principles

1. One global `User` identity and one authentication architecture.
2. Multiple independently authorized `Membership` records (and verified guardian relationships).
3. Institution-specific roles via `RoleAssignment` + `Authorization::RoleCatalogue`.
4. Resource-level permissions via `Authorization::Gate` / `ResourceScope`.
5. Solution entitlements via `Entitlements::Gate` (separate from membership).
6. Presentation persona (`Workspace::Persona`) is **not** authorization.

## Context resolution

Active institutional context is always resolved from the authenticated session membership (`Auth::SessionManager`). Browser-supplied context IDs are not trusted.

On switch (`InstitutionalContextsController#update`):

- Membership is revalidated as operable.
- `Current` institutional context is cleared.
- Flash is cleared before a fresh notice.
- Next request recalculates Gate, navigation, dashboard contributions, and entitlements.

### Solution workspace context (ED2-NAV-01)

Institution context and solution workspace context are distinct:

- Institution switcher selects organisation/school membership.
- Workspace switcher selects Core or an authorized operational solution (`Navigation::WorkspaceCatalogue`).
- Active solution workspace is derived from the request path, not client-only state.

See `docs/architecture/ED2_CONTEXT_AWARE_WORKSPACES.md`.

## Persona presentation

| Presentation | Source roles (priority) | Shell |
|---|---|---|
| Owner | organisation_owner / school_owner | Existing premium institutional workspace |
| Administrator | school_administrator (without ownership) | Same shell; operations emphasis |
| Teacher | teacher without management roles | Teaching nav: My classes/subjects/students/profile |
| Guardian | parent_guardian + verified portal relationship | `/family` family shell |
| Prepared (not dedicated) | bursar, admissions_officer, librarian, general_staff | Shared shell; expand with Finance/Admissions/etc. |

## Records vs accounts

| Record | Does not imply |
|---|---|
| StaffMember | Authenticated account |
| Guardian | Portal access |
| Student | Login |
| Contact email/phone | Identity proof |

Staff activation reuses `Invitations::Issuer` / `Acceptor` with `target_staff_member` linking. Account states on staff profile: not invited, invitation pending, invitation expired, account linked, access suspended.

## Guardian portal security disposition

**SECURITY-BLOCKED for product-wide onboarding.**

Access requires:

- `Guardian.user_id == actor.id`
- Active relationship of type `parent` or `guardian`
- `portal_access_authorized == true`

Emergency/financial contacts alone never grant access. Product portal flag remains off (`Family::AccessPolicy::PRODUCT_PORTAL_ENABLED = false`). Isolated verified relationships are allowed for testing only.

## Free Core

Teachers and parents receive meaningful Core experiences without paid subscriptions. Teacher/parent memberships do not consume management-seat allowances by themselves. Commercial discovery targets decision-makers (billing.subscription.read), not ordinary teachers.
