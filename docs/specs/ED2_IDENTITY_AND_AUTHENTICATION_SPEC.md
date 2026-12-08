# ED2 — Identity and authentication specification

**Status:** Proposed UX is **approved** (D-004); providers/implementation **PROPOSED** pending PoC (O-02, P-IAM-001)

## Approved UX

- Phone-first passwordless OTP sign-in.
- Invitations delivered by **SMS**, not email.
- Email is optional communication attribute — **not** mandatory sign-in identifier.

## Lifecycles

1. **Invitation:** create → SMS send → expiring single-use token → accept/claim → membership active. Resend cooldown; revoke; audit.
2. **OTP challenge:** issue → verify → session. Attempt limits; cooldown; rate limits; anti-enumeration (uniform responses).
3. **Verified phone match** required to claim invitation (BR-IAM-0009).
4. Existing account: add membership without duplicate identity merge surprises.

## Security

- E.164 international normalization (P-IAM-001) — Ghana pack is one country config (R-02).
- SMS abuse prevention; provider fail-closed dispatch.
- Session management; device list; remote revoke.
- Secure recovery + phone change with step-up; SIM-swap / recycled number risks documented — stronger verification for sensitive ops.
- Guardian-managed access for younger students.
- Web + mobile auth contracts; Learn child credentials OPEN.
- Dev teacher login must not exist in V2 production (BR-IAM-0023).

## Non-goals this checkpoint

No provider selection finalized; no live SMS; Clerk not assumed as V2 SoT.
