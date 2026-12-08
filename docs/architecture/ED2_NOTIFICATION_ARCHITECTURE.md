# ED2 — Toast and Notification Centre

**Status:** Proposed · D-009

## Separation

| Channel | Purpose | Persistence |
|---|---|---|
| Toast | Immediate action feedback | Ephemeral |
| Task progress | Long job stages | Task record + optional toast |
| Notification Centre | Important / actionable events | Durable until read/archive |
| Push (mobile) | High-priority subset | Device delivery + durable copy |

Toasts are **never** the sole record of important events (payments posted, invites accepted, report released, payout approved).

## Features

Deduplication keys · priority · safe undo windows where designed · preferences · deep links to authorized records · a11y live regions · delivery recovery · cross-page Turbo delivery.

Preferences respect channel (in-app/SMS/email/push) without enabling SMS invite bypass of Core rules.
