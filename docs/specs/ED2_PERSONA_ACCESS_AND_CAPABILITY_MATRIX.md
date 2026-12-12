# ED2 Persona Access and Capability Matrix

**Checkpoint:** ED2-07P  
**Source of truth for enforcement:** `Authorization::RoleCatalogue` + `PermissionCatalogue` + Gate

## Default role permissions (effective after ED2-07P)

### Ownership / administration

| Capability | Org owner | School owner | School admin |
|---|---|---|---|
| School settings / campuses / academic structure | Yes* | Yes | Yes |
| People (students/staff/guardians) | Yes* | Yes | Yes |
| Memberships read/manage | Yes | Yes | Yes (manage yes; roles.assign **No**) |
| Roles.assign | Yes | Yes | **No** |
| Invitations | Yes | Yes | Yes |
| Billing subscription read | Yes | Yes | Yes (discovery) |
| Billing subscription manage / purchase | Yes | Yes | **No** |
| Billing entitlements manage | Yes | Yes | **No** |
| Timetable configure + availability/workload/facilities/rules | Yes | Yes | Yes |
| Timetable generate/publish | Yes (future) | Yes (future) | Yes (future) |
| Ownership transfer / org restructure / platform admin | Existing step-up / blocked | Existing step-up / blocked | **No** |

\*Organisation-scoped where applicable.

### Teaching / family / other

| Capability | Teacher | Parent/Guardian | Bursar | General staff |
|---|---|---|---|---|
| teaching.assignments.read | Yes | No | No | No |
| teaching.roster.read (assigned classes only) | Yes | No | No | No |
| teaching.profile.manage (display name only) | Yes | No | No | No |
| family.children.read | No | Yes | No | No |
| notifications.read | Yes | Yes | Yes | Yes |
| people.*.manage | **No** | **No** | students only | **No** |
| billing.subscription.manage | **No** | **No** | Yes | **No** |
| timetable.read | Yes | Yes (published future) | No | Yes |
| timetable.configure | **No** | **No** | No | No |

## Proposed refinements (documented, not silently granted)

1. Campus administrator as explicit role key if product requires narrower school_admin campus scope beyond membership.scope_type=campus.
2. Teacher self-service availability submission — blocked until approval workflow exists.
3. Headteacher dedicated presentation — use school_administrator + future contribution packs.
4. Child authentication — remains security-gated; student role exists in catalogue but child accounts are not activated.

## Navigation vs enforcement

Navigation hides unauthorized sections for clarity. Direct URL requests must still fail Gate authorization (verified in teaching/billing integration tests).
