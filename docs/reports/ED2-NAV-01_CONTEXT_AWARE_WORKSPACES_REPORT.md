# ED2-NAV-01 — Context-aware solution workspaces

**Status:** Implemented for local owner review  
**Date:** 12 December 2026  
**Architecture:** [ED2_CONTEXT_AWARE_WORKSPACES.md](../architecture/ED2_CONTEXT_AWARE_WORKSPACES.md)  
**Evidence:** [docs/acceptance/ED2-NAV-01/](../acceptance/ED2-NAV-01/)

## Shared architecture implemented

EduSentrix now distinguishes free Core from subscribed commercial solution workspaces inside the existing application shell.

| Layer | Delivery |
|---|---|
| Workspace registry | `Navigation::WorkspaceCatalogue` + `Navigation::WorkspaceDefinition` |
| Availability | `Navigation::WorkspaceAvailability` (entitlement ∧ authorization ∧ operational surface) |
| Sidebar catalogues | `Navigation::Registry` accepts `request_path` / workspace context |
| Universal switcher | Sidebar control below institution context (`_workspace_switcher`, Stimulus `workspace-switcher`) |
| Route ownership | Most-specific prefixes; Core is fallback |
| Design Studio | `/design-studio/workspaces` demonstration compositions |

## Existing infrastructure reused

- `layouts/workspace.html.erb` shell, collapse and mobile drawer (`workspace-shell`)
- Institution switcher chip → `/institutional_context` (unchanged, distinct from solution switcher)
- `Authorization::Gate`, `Entitlements::Gate`, `Finance::Access`, `Timetable::Access`
- Solutions marketplace and Billing routes (Discovery section)
- Notifications and Task centre chrome
- Canonical tokens / Modern Violet / Outfit + Source Sans 3 / shared ViewComponents

No second application shell, marketplace, or entitlement system was introduced.

## Core navigation preservation

Core retains Home, institution, people, academic setup (including School week), team, invitations, Solutions marketplace and Billing.

Finance and Timetable no longer appear as ordinary Core sidebar rows once they are available through the workspace switcher.

## Finance navigation

Finance workspace sidebar (ED2-08A only):

- Overview → `/workspace/finance`
- Finance Inbox → `/workspace/finance/requests` (when a book exists and read/governance is allowed)
- Core workspace return link

Redundant horizontal Overview / Inbox tabs were removed. Inbox status filters remain as page-level tabs.

No ED2-08B–08F placeholders were added.

## Entitlement and authorization

- Switcher **My Solutions** lists only workspaces the current identity can open for the current school.
- Test School Edited’s manual Finance development entitlement continues to grant local owner access without published Finance pricing.
- Unauthorized Finance document navigations fall back to Core; fetch/XHR probes remain `403`.
- Expired entitlements do not appear as operational workspaces.

## Routing and context behaviour

- Active workspace is derived from the authorized path on every request (deep link, refresh, Turbo, back/forward).
- Institution switching and solution switching remain separate controls.
- Owner browser capture confirmed Core switcher + Finance dedicated sidebar for Elorm Tester / Test School Edited.

## Browser evidence

| File | Capture |
|---|---|
| `core-1440.png` | Core with switcher open (Core / Finance / Discovery) |
| `core-1280.png` | Core desktop |
| `core-390.png` | Core mobile |
| `finance-1440.png` | Finance workspace sidebar + setup |
| `finance-1280.png` | Finance laptop |
| `finance-768.png` | Finance tablet |
| `finance-390.png` | Finance phone |
| `owner-browser-capture.log` | DOM assertions from capture script |

## Regression results (exact)

| Gate | Result |
|---|---|
| Focused navigation unit/integration | 17 runs, 97 assertions, 0 failures (`workspace_catalogue`, adaptive registry, context navigation, sidebar) |
| Finance browser + context nav | 10 runs, 93 assertions, 0 failures |
| Sidebar browser | 1 run, pass (included in browser-regressions after unsandboxed re-run with Finance suite) |
| Full Rails suite | **610 runs, 5,714 assertions, 0 failures, 0 errors, 0 skips** |
| Brakeman | 0 errors, 0 warnings |
| Zeitwerk | All is good |
| Design tokens | OK (no drift) |
| Tailwind build | Done |

## Owner environment protection

- No restart of owner-managed processes
- No commit / push / deploy
- No migration
- Scheduling draft `430bfb95-610f-46da-b68b-3671b0de630f` preserved
- Finance development entitlement unchanged
- No financial operational rows created

## Remaining limitations

- Timetable solution sidebar is Overview + Core return only (configuration surface as previously shipped).
- Finance Inbox appears after book setup; Overview alone is shown during first-time setup.
- Later Finance modules (fees, collections, reconciliation, expenses, budgets, reports) must register destinations only when implemented.
- Collapsed desktop switcher shows the workspace icon; expand to open the full panel (existing collapse convention).

## Instructions for future solution workspaces

1. Add a `WorkspaceDefinition` to `Navigation::WorkspaceCatalogue::SOLUTIONS`.
2. Implement `WorkspaceAvailability` visibility using existing Gate/Access helpers.
3. Add a Registry catalogue branch with only shipped destinations.
4. Keep purchase publication independent of development entitlements.
5. Extend `/design-studio/workspaces` when the pattern changes.

## Owner review checkpoint

Ready for consolidated owner review of context-aware workspaces. ED2-08A Finance acceptance may continue. Scheduling remains suspended. ED2-08B not started.
