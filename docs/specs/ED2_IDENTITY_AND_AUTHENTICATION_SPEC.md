# ED2 — Identity and authentication specification

**Status:** Approved UX (D-004) · **ED2-03 PoC implemented** (2026-12-08) · Remaining O-02 provider/recovery/child decisions OPEN

## Approved UX

- Phone-first passwordless OTP sign-in.
- Invitations delivered by **SMS**, not email (simulated locally until provider authorized).
- Email is optional communication attribute — **not** mandatory sign-in identifier.

## Implemented (ED2-03)

1. **OTP challenge:** issue → verify → session. Purpose-bound (`registration`, `sign_in`, `invitation_accept`, `step_up`). Attempt limits; cooldown; destination/IP rate limits; anti-enumeration; HMAC digests; single-use atomic consume.
2. **Sessions:** revocable `AuthSession` cookie `edusentrix_session`; rotation; logout; inactive rejection; membership-aware context switch.
3. **Invitation:** create → simulated SMS → expiring single-use token → OTP accept → membership + role. Restricted invitable roles; audited.
4. **School owner registration + guided onboarding** with transactional idempotent institutional provisioning.
5. **Cable:** session cookie identity; suspended/revoked memberships cannot keep institutional subscriptions.
6. **Dev Lab:** persona sessions via canonical `Auth::SessionManager` only; delivery inspection for OTP/invitation secrets (encrypted payload / adapter memory — not app logs).

## Security

- E.164 international normalization (P-IAM-001) — Ghana default country configuration.
- SMS abuse prevention; provider dispatch fail-closed (`Edusentrix::ExternalDispatch`).
- Contact-change recovery and SMS-only privileged step-up remain **disabled** until O-02 completes.
- No administrator override recovery, KBA, or universal recovery codes.
- Dev Lab persona routes unavailable outside local opt-in development/test.

## Remaining O-02

- Production SMS provider
- Email sign-in (if ever)
- Recovery beyond verified-phone OTP
- Step-up factor for contact changes / privileged grants / financial authority
- Child / Learn identity

## Non-goals this checkpoint

No live SMS/email; no Clerk/IdP; no ED2-04 dashboards; no DEP-01 hosting.
