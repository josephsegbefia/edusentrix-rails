# ED2 — Communications architecture specification

**Status:** Proposed · D-005 · Addresses R-08 inbound tenant hypotheses

## First-class capabilities

School virtual mailboxes · departmental aliases · inbound/outbound email · parent↔school threading · staff replies to external addresses · conversation-bound reply tokens · verified sender relationships · unknown-sender review/quarantine · shared inboxes · assignment · internal notes · attachments · delivery/bounce/complaint · retry · spam/abuse · SMS · preferences · branding · audit.

## Rails evaluation

- **Action Mailer** outbound.
- **Action Mailbox** inbound (scaffold gap — add in ED2-05).
- Provider adapters (Brevo/Resend/etc.) behind ports — selection O-05.

## Tenant isolation (critical)

- Reply tokens bind school + conversation (+ platform/billing where applicable) (BR-COM-0001).
- Outbound rejects school mismatch (BR-COM-0003).
- Inbound fallback/unrouted paths: **quarantine on ambiguity**; never attach to wrong tenant (R-08). Durable idempotent processing.

## Baseline vs Connect

Account invitations / security SMS are **Core P0** and must not require Connect purchase (MOD-05).
