# ED2-00A — Domain and dependency map (preliminary)

**Status:** Preliminary — for ED2-00B/00C refinement
**Snapshot:** `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`
**Authority:** V2 master spec controls product direction; V1 is evidence only.

## 1. Proposed V2 domain boundaries

```
                    ┌─────────────────────────────┐
                    │  Platform Ops (Appsentrix)  │
                    │  billing · support · sales  │
                    └─────────────┬───────────────┘
                                  │ audited access
┌─────────────────────────────────┴─────────────────────────────────┐
│                         S-00 Core                                 │
│  Identity · Memberships · Schools/Orgs · People · Periods ·       │
│  Entitlements · Audit · Localization · Imports · Settings         │
└───────┬──────────┬──────────┬──────────┬──────────┬───────────────┘
        │          │          │          │          │
   S-01 Timetable  S-02 Finance  S-03 Connect  S-04 Attendance  S-05 Admissions
        │          │          │          │          │
        └──────────┴─────┬────┴──────────┴──────────┘
                         │ optional integrations
                    S-06 Academics
                         │
              S-07 Teaching (P2) · S-08 Workforce (P2)
              S-09 Library (P2) · S-10 Commerce (P2)
                         │
              S-11 Learn (API P0) · S-12 Intelligence (interfaces P0)
```

**Cross-cutting (required early):** TASK (durable jobs), NTF (toasts/notifications), RT (real-time outbox), UX Design System, ENG security/tenancy.

## 2. V1 → V2 mapping (structural)

| V1 structure | V2 expectation | Dependency risk |
|---|---|---|
| `School` as sole tenant root | Organisation → School → optional campus (TEN-01) | Migration model gap; no Organisation today |
| `User` + `UserMembership` + Clerk | Global identity + scoped memberships; phone OTP (IAM) | Clerk coupling; email-required User |
| `billing_owner` | Distinct School Owner + billing authorities | Persona gap vs D-003 |
| Feature keys in subscriptions | Independently adoptable solutions MOD-01–05 | Missing keys for some modules |
| `/api/admin` mega-surface | Domain services + versioned `/api/v1` | Contract redesign for Konect/Learn |
| Inngest + `BackgroundJob` | Solid Queue + Task Centre | Conceptual port strong |
| SSE + polling | Action Cable / Turbo + mobile invalidation | RT rewrite |
| MongoDB ObjectIds | PostgreSQL + crosswalk | MIG critical path |

## 3. Independent adoption risks (MOD)

| Scenario | V1 observation | Risk if copied blindly |
|---|---|---|
| Finance-only school | Fees/finance work without timetable UI requirement, but onboarding/launch may still push academic setup | Forced ERP onboarding |
| Timetable-only | Timetable needs classes/teachers/subjects; feature key for timetable not obvious in `FEATURE_KEYS` | Entitlement/nav inconsistency |
| Connect-only | Email/SMS exist; invitations currently dual email/SMS; operational SMS must not require paid Connect | MOD-05 violation risk |
| Learn without school ERP | Learn mobile auth is separate; independent learner commercial option still OPEN (O-08) | Scope creep |
| Attendance without Timetable | Attendance models/pages exist independently — aligns with master | Preserve independence |

## 4. Critical dependency edges

### Must exist before commercial modules

1. **Core tenancy + IAM** (phone identity, memberships, owner persona, entitlements enforcement)
2. **Task Centre + notification + real-time primitives**
3. **Country/currency/phone packs** (break Ghana hardcoding)
4. **Audit + file storage**

### Module edges observed in V1

| From | To | Nature |
|---|---|---|
| Finance | Students/guardians | Required payor linkage |
| Finance | Paystack/webhooks | External confirmation |
| Connect email | School + routing tokens | Tenant mailbox binding |
| Academics | Periods, subjects, classes, attendance snapshots | Grading inputs |
| Timetable | Classes, teachers, subjects, rooms/schedule | Collision checks |
| Report cards | Assessments + attendance | Snapshot composition |
| Learn | Student records + entitlements + parent mediation | Access control |
| Konect assess scanner | Exam papers / submissions | Academic ops |
| Subscriptions | Almost all nav/API gates | Entitlement fail-closed |
| Leo AI | Many domains | Optional assist only |

### Cyclic / consolidation warnings

- **Fees vs Finance** admin routes overlap — consolidate into Finance workspace (FIN-02).
- **Messages vs Email vs Notices vs Communications** — four overlapping Connect surfaces.
- **Teacher studio vs Learn vs Academics** — assignment/quiz boundaries unclear.
- **User.role/schoolId deprecated** but still referenced in auth callback paths — dual-read migration hazard.

## 5. Suggested ED2-00B extraction order

| Order | Domain | Why first | Primary evidence |
|---|---|---|---|
| 1 | IAM / invitations / membership | D-004, safety, identity crosswalk | `lib/invitations`, `lib/auth`, Invitation model, tests/invitations |
| 2 | Finance invariants | Money integrity, migration blocker | `lib/fees`, payments, Paystack webhook, reconciliation |
| 3 | Email COM security | D-005, tenant isolation hypotheses | `lib/email/**`, inbound webhooks, dispatch tests |
| 4 | Entitlements / subscriptions | Independent adoption | `feature-keys.ts`, subscription specs/tests |
| 5 | Academics grading/report cards | ACA-01 integrity | assessment-engine tests + root specs |
| 6 | Timetable constraints | TIM-01 | `lib/timetable`, timetable tests + reboot specs |
| 7 | Attendance + admissions | P1 solutions | models + persona APIs |
| 8 | Mobile API contracts | D-006 | `/api/parent`, `/api/konect`, `/api/learn/mobile` |
| 9 | Teaching / library / commerce / meetings / polls / fundraising | Classify keep/defer | respective trees |

## 6. Missing evidence / access

| Item | Impact |
|---|---|
| Konect mobile app repository | Cannot audit UI reuse vs rewrite (O-08) |
| Learn mobile app repository | Same; Learn API only |
| Production config / provider contracts | Cannot claim live SMS/email/payment readiness |
| Authoritative runtime of dirty working tree vs HEAD | SMS invitation files modified locally — confirm which revision is “current product” |
| Organisation/campus product decision | Blocks TEN-01 schema (O-03) |

## 7. Data migration dependency sketch

```
Mongo School ──► PG organisation?/school + country pack
Mongo User + Membership + Clerk IDs ──► identity crosswalk (phone-first; email optional)
People (Student/Teacher/Guardian) ──► business records + links
Finance graph ──► reconcile then cut over (no silent balance reset)
Email threads/messages/tokens ──► preserve routing security properties
Academics history ──► immutable released artefacts
Learn accounts ──► separate auth domain mapping
Subscriptions/obligations ──► commercial continuity
```

No dual-write strategy approved yet (MIG / O-12).
