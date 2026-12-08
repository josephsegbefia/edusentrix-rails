# ED2-00C — Owner decision pack (grouped)

**Purpose:** Minimize approval cycles by grouping related architectural decisions.
**Status:** Owner approved Groups **A–H** on **2026-12-08** (ED2-00-M).  
**Preserve exact meanings:** P-ACA-001, P-001, P-COMCL-001, P-RT-001, P-IAM-001 (and hosting/Learn/Design authorizations).  
**Gates remain:** See Group E and per-decision conditions — approvals ≠ completed implementation.


---

## Group A — Identity & ownership (blocks ED2-03)

| ID | Context | Options | Recommendation | Evidence | Trade-offs | Security | Commercial | Dependencies | Reversibility | PoC | Owner approval |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **P-001** | No `school_owner`; `billing_owner` narrower | (1) Rename billing_owner→owner (2) Owner + separate billing roles (3) Keep V1 as-is | **(2)** Owner preset + distinct billing authorities | D-003; BR-IAM-0004; R-03 | Migration mapping complexity vs correct SoD | Prevents payment-setup conflation with governance | Clear buyer vs operator | O-03 matrix | Medium — role remap | Membership migration rehearsal | **Approved 2026-12-08** |
| **P-IAM-001** | Ghana-only phone normalize | (1) Keep GH (2) E.164 packs (3) Defer international | **(2)** E.164 + country packs | D-002/D-004; BR-IAM-0008; R-02 | Broader validation surface | Reduces lock-in; SIM-swap still residual | Enables multi-country | Country packs | High pre-launch | OTP+SMS staging PoC | **Approved 2026-12-08** |
| **O-02** | Auth provider stack | Clerk-like vs first-party OTP vs hybrid; passkeys/step-up/recovery; child Learn identity | First-party phone OTP adapters + step-up; Learn child model explicit | R-01; IAM rules | Build vs buy | Provider compromise blast radius | SMS cost | P-IAM-001 | Medium | ED2-03 PoC | **Approved 2026-12-08** |
| **O-03** | Org/campus + full permission matrix | Adopt TEN-01 as proposed vs flatten | Adopt proposed hierarchy + matrix in personas spec | R-04; R-16 | Modeling cost | Isolation clarity | Multi-school plans | P-001 | Medium pre-data | None beyond design review | **Approved 2026-12-08** |

---

## Group B — Academics canonical path (blocks ED2-10)

| ID | Context | Options | Recommendation | Evidence | Trade-offs | Security | Commercial | Dependencies | Reversibility | PoC | Owner approval |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **P-ACA-001** | Dual assessment-engine vs legacy gradebook | (1) Engine canonical (2) Keep dual (3) Legacy canonical | **(1)** Engine canonical; legacy migrate/read-only | BR-ACA-0004; R-28; R-34 | Migration transform work | Avoid dual ledgers / grade disputes | Trust in reports | Curriculum packs | Low after cutover | Golden calc tests | **Approved 2026-12-08** |

---

## Group C — Platform sync & commercial enforcement (blocks ED2-02/06)

| ID | Context | Options | Recommendation | Evidence | Trade-offs | Security | Commercial | Dependencies | Reversibility | PoC | Owner approval |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **P-RT-001** | Partial SSE/polling | (1) Keep SSE (2) Outbox+Cable+mobile invalidation (3) Poll only | **(2)** Outbox + Action Cable / mobile | D-010; BR-PLAT-0004; R-13/R-30 | Infra complexity | Scoped subscriptions mandatory | UX differentiator | Solid Cable scaffold | Medium | Latency harness | **Approved 2026-12-08** |
| **P-COMCL-001** | Missing feature keys; soft-open enforcement | (1) Keep soft-open (2) Fail-closed + complete keys | **(2)** Fail-closed production; add Timetable/Attendance/Library/Commerce keys | BR-COMCL-0002/0003; R-15; R-31 | Breaks misconfigured tenants (desired) | Prevents unpaid module use | Revenue integrity | Solutions catalogue | Low once shipped | Entitlement test suite | **Approved 2026-12-08** |
| **O-07** | Pricing/trials/grace | Defer numbers; approve lifecycle states only | Approve **lifecycle shape** now; prices later | R-24 | — | Fail-closed still required | Core commercial | P-COMCL-001 | High for prices | None | **Approved lifecycle only**; prices still OPEN |

---

## Group D — Removals & deferrals (blocks silent scope loss)

| ID | Items | Recommendation | Approval |
|---|---|---|---|
| **P-002** | OTPChallenge (V1-F-1608 / BR-IAM-0012); legacy Invite (V1-F-1607 / BR-IAM-0011) | Remove-candidates after dependency confirmation; **do not migrate as auth** | **Required before removal** |
| **BR-IAM-0023** | Dev teacher login | Ensure absent/disabled in V2 prod | **Approved** — prod bypass prohibited |
| **P-003** | Meetings V1-F-1601; polls V1-F-1602; fundraising V1-F-1603 | Defer from P0/P1 unless prioritized | **Approved** deferral |
| Disposition register | All 18 previously unmapped features classified | Accept keep/improve/consolidate/defer homes | **Accepted** |

---

## Group E — Outstanding decisions (gates preserved — not finalized as implementation)

Owner confirmed these remain gated. O-10 hosting cluster approved via Group F with PoC conditions; O-09 supporting assets still partially OPEN beyond approved Modern Violet palette.


| ID | Recommendation | Gate |
|---|---|---|
| **O-05** | Choose email provider + DNS/alias pattern; quarantine ambiguous inbound (R-08) | ED2-05 |
| **O-06** | Payment providers per country pack; finance invariants from FIN spec; accounting scope = collections not full GL | ED2-08 |
| **O-04** | First launch countries/languages/curriculum — candidates only until regulatory evidence | Market gate |
| **O-08** | Obtain Konect/Learn repos before contract freeze; independent learners remain proposed | Mobile gate |
| **O-09** | Supporting design tokens/fonts/logo | ED2-01 |
| **O-10** (sizing/telemetry details) | Remaining operational sizing after Group F approvals | ED2-02 |
| **O-11** | Advanced solver/exams P2 | ED2-07/10 |
| **O-12** | Migration ownership, pilot order, financial reconcile, rollback | ED2-00-M/14 |
| **O-01** | Version pins | **Observed** Ruby 4.0.10 / Rails 8.1.4.1 / PostgreSQL via `pg` — confirm as official pins | ED2-00-M |

---

## Group F — Hosting & deployment (blocks ED2-02 production topology)

| ID | Context | Options | Recommendation | Evidence | Trade-offs | Security | Commercial | Dependencies | Reversibility | PoC | Owner approval |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **P-HOST-001** | Deploy manager on Hetzner | (1) Coolify+Docker (2) Kamal+Docker (3) Hybrid | **(1)** after PoC; retire Kamal from prod path if Coolify wins | Owner Hetzner direction; scaffold Kamal | Learning curve; WS proxy config | Control plane hardening | Ops cost predictability | Docker images | Medium pre-prod | Staging deploy of web+worker+Cable | **Approved 2026-12-08** |
| **P-HOST-002** | Hetzner locations | Single region vs multi | Pilot single region; document residency for expansion | Hosting §11–12 | Latency vs compliance | Physical access/control | Market entry | O-04 packs | Low early | None beyond quote | **Approved 2026-12-08** |
| **P-HOST-003** | PostgreSQL ops | Coolify-embedded vs dedicated + PITR | **Dedicated + PITR + off-server encrypted WAL** for production | ENG-01 | Cost vs durability | Backup key custody | Trust for fees/academics | Workers/web | Hard after cutover | Restore drill | **Approved 2026-12-08** |
| **P-HOST-004** | Object storage | Hetzner Object Storage / MinIO / other S3 | S3-compatible; prefer Hetzner-native if fit | Active Storage gap | Ops burden of MinIO | Bucket IAM | Attachment durability | Mail/files | Medium | Signed URL test | **Approved 2026-12-08** |
| **P-HOST-005** | RPO/RTO classes | Adopt proposed table vs custom | Use as **working targets** until measured | Hosting §8 | Over-promising risk | — | Contractual exposure | Backups | High until published | Restore timings | **Approved as working targets**; validate before SLAs |

## Group G — EduSentrix Learn independence

| Decision | Status | Conditions |
|---|---|---|
| Architectural support for independent learners (school membership not mandatory for every learner) | **Approved 2026-12-08** | Architectural accommodation only — not consumer product launch; age-appropriate identity, guardian consent, privacy, mobile compatibility remain gates |

## Group H — Design Studio

| Decision | Status | Conditions |
|---|---|---|
| ED2-01 Design Studio authorized | **Approved 2026-12-08** | No business-domain implementation; stop for visual acceptance between 01 slices |

## Closure note (ED2-00-M)

- Architecture groups A–H recorded approved with conditions.
- Discovery phase CLOSED.
- Country readiness, pricing, providers, mobile contract freeze, infra provisioning remain gated as specified.
- **No servers provisioned; no Coolify/Kamal remote install; no live deploy; V1 read-only.**
