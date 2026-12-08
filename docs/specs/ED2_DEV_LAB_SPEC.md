# ED2-DEV-01 — Development Lab Specification

**Status:** Foundation retained for ED2-02D–F · further dashboards deferred  
**Portal:** `/dev-lab`  
**Separate from:** Design Studio (`/design-studio`)  
**Acceptance note:** Owner acceptance will shift primarily to hosted staging (`rails.edusentrix.app`) after ED2-DEP-01; Dev Lab remains a local developer aid.

## Purpose

Practical, reusable development testing environment for continuous workflow exercise during the accelerated sprint. Feature-driven and lightweight — not a separate lengthy phase.

**Defer:** elaborate diagnostic dashboards and nonessential simulation interfaces. Keep seeds, allowlisted demos and deterministic scenarios.

## Security

| Rule | Implementation |
|---|---|
| Explicit opt-in | `DEV_LAB_ENABLED=true` required |
| Development/test only | Disabled when `Rails.env` is production or staging |
| Route constraint | Routes only match when `DevLab.enabled?` |
| Controller guard | `before_action` returns 404 if disabled |
| Local only | Non-local requests → 403 |
| No auth bypass | Persona sessions use canonical `Auth::SessionManager` (ED2-03) |
| Allowlisted demos | Fixed `DEMO_ACTIONS` only — no arbitrary job execution |
| No secrets | Diagnostics omit credentials and sensitive values |

Hidden links are not a security boundary.

## Demo data

Deterministic fictional scenarios tagged with `demo_key`:

- Sunrise Education Group → Sunrise Academy, Sunrise International School
- Oakwood Education Trust → Oakwood Preparatory School, Empty Demo School
- Personas: platform admin, org owner, school owner/admin, teacher, bursar, parent, student, multi-school, independent learner, suspended user, suspended/revoked memberships

### Tasks

```bash
bin/rails demo:seed
bin/rails demo:validate
CONFIRM=yes bin/rails demo:restore   # demo_key records only
```

Never truncates the database. Never deletes marketing enquiries.

## Sections

Overview · Institutions · Personas · Permissions · Events/outbox · Background jobs · Task progress · Audit · Notifications · Local storage · System health · Roadmap

## Progressive roadmap

- **ED2-02A–C:** institutions, personas, tasks, portal (done)
- **ED2-02D–F:** job/outbox/realtime/audit/notification/storage diagnostics (done)
- **ED2-03:** allowlisted demo persona sessions via canonical auth (**done**) + OTP/invitation delivery inspection
- **Later:** solution-specific demo records as each phase lands

## HOW TO TEST THIS FEATURE

- **URL:** http://127.0.0.1:3000/dev-lab  
- **Enable:** `DEV_LAB_ENABLED=true` in the owner-managed server environment, then restart Rails  
- **Seed:** `bin/rails demo:seed`  
- **Worker:** `bin/jobs` or `DEV_LAB_ENABLED=true bin/dev`  
- **Persona:** allowlisted fictional memberships → canonical session cookie (local/opt-in only)  
- **Actions:** allowlisted demos 1–8 on Events/Jobs/Tasks/Audit/Notifications/Storage  
- **Expected:** real development rows appear; marketing intact  
- **Negative:** with `DEV_LAB_ENABLED=false` (or unset), `/dev-lab` returns 404  
- **Limitation:** no authentication impersonation in this checkpoint
