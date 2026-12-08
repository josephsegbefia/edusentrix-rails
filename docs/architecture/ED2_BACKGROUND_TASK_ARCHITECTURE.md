# ED2 — Background jobs and Task Centre

**Status:** Proposed · D-009 · Solid Queue scaffold present

## States

`queued` → `preparing` → `running` → `finalizing` → (`completed` | `partially_completed` | `failed`) with `retrying` and `cancelled` side-states.

## Requirements

- Persistent `Task` record: owner, school, type, progress (0–100 or stage labels), result link, error summary, timestamps.
- Progress: measured when available; else meaningful stages.
- User may navigate away; job continues; completion/failure → Notification Centre (+ optional toast if still connected).
- Cancellation: cooperative flag; partial results retained when safe.
- Idempotent handlers; restart-safe; tenant + permission checked at enqueue **and** execute.
- Entitlement fail-closed for module-scoped tasks.
- Long imports/exports/migrations never depend on an open browser tab.

## Access

Task Centre lists tasks visible to actor (own + delegated school ops). Platform Ops separate plane.
