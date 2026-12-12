# ED2 — Context-aware solution workspaces

**Checkpoint:** ED2-NAV-01  
**Status:** Implemented foundation (local)  
**Shell:** Shared `layouts/workspace` — one application shell, many specialized workspaces

## Product principle

EduSentrix is one connected platform. Core manages the institution. Each commercial solution provides a focused operational environment. Users move between authorized workspaces through a universal switcher without duplicated infrastructure.

## Shared architecture

| Concern | Implementation |
|---|---|
| Workspace metadata | `Navigation::WorkspaceCatalogue` / `Navigation::WorkspaceDefinition` |
| Availability | `Navigation::WorkspaceAvailability` (entitlement ∧ authorization ∧ operational surface) |
| Sidebar items | `Navigation::Registry` with `workspace:` / `request_path:` |
| Switcher UI | `workspace/shared/_workspace_switcher` + `workspace-switcher` Stimulus controller |
| Route ownership | Most-specific path prefixes (`/workspace/finance`, `/workspace/timetable`); Core is fallback |
| Institution context | Unchanged school/org chip → `/institutional_context` |

Preserve distinctions: commercial purchase ≠ implementation ≠ institutional entitlement ≠ individual authorization.

## Registered workspaces (ED2-NAV-01)

| ID | Kind | Entry | Notes |
|---|---|---|---|
| `core` | Core | `/workspace` | Free institutional navigation; Solutions marketplace + Billing remain here |
| `finance` | Solution | `/workspace/finance` | ED2-08A Overview (+ Finance Inbox when a book exists) |
| `timetable` | Solution | `/workspace/timetable` | Configuration workspace when entitled / test-bypass |

Unfinished modules must not be registered as operational workspaces.

## Core vs solution navigation

- Core no longer lists Finance or Timetable as ordinary sidebar rows once they are available through the switcher.
- Solution sidebars replace Core menu groups while keeping Notifications and Task centre.
- Each solution sidebar includes an explicit **Core workspace** return link.
- Horizontal Finance Overview / Inbox tabs were removed; Inbox status filters remain page-level.

## Registering a future solution workspace

1. Add a `WorkspaceDefinition` to `Navigation::WorkspaceCatalogue::SOLUTIONS` with stable `id`, icon, `path_prefixes`, `solution_key` and entry helper.
2. Implement visibility in `Navigation::WorkspaceAvailability` (reuse Gate / Access helpers — do not invent a parallel entitlement system).
3. Add a `*_workspace_catalogue` branch in `Navigation::Registry` exposing only shipped destinations.
4. Keep marketplace purchase state independent; development entitlements (`source: manual`) may enable local access without published prices.
5. Add Design Studio coverage under `/design-studio/workspaces` when the pattern changes materially.

## Security and context transitions

- Active workspace is derived from the authorized request path on every load (Turbo, refresh, deep link).
- If Finance access is denied, HTML document navigations fall back to Core; fetch/XHR probes receive `403`.
- Institution switching re-runs Gate, Registry and Availability on the next request.
- Never treat a subscription alone as permission for every Finance operation.
