# ED2-04A–E — Consolidated completion report

**Date:** 2026-12-08  
**Scope:** Adaptive School Owner workspace shell, dashboard, institutional management, team & permissions, solution marketplace + entitlement integration  
**Status:** **IMPLEMENTED — awaiting owner review**  
**ED2-04F–G:** **Not started**  
**Deploy / commit / push:** **Not performed** (owner authorization required)

---

## Verdict

ED2-04A–E is functionally delivered for local development review. Core institutional workflows, permission-aware navigation, real dashboard data, and a fail-closed solutions catalogue are in place. Commercial activation, pricing, people/academic domain modules, and hosted deployment remain out of scope.

**Recommendation for ED2-04F–G:** **GO** after owner review of this checkpoint — pending acceptance of shell UX, institutional workflows, and remaining limitations below.

---

## Implemented functional capabilities

### ED2-04A — Adaptive application shell
- Collapsible desktop sidebar + responsive mobile navigation overlay
- Institutional context label + role labels; context switcher only when multiple eligible memberships exist
- Page titles, breadcrumbs, account menu, notifications entry, task centre entry
- Centralized `Navigation::Registry` (permission + entitlement + route availability)
- Light mode only; Modern Violet; Plus Jakarta Sans / Inter / Lucide icons
- Existing marketing illustrations preserved and reused on dashboard/empty states

### ED2-04B — School Owner dashboard
- Personalized welcome; school/organisation identity
- Real counts: schools in scope, campuses, active team, pending invitations, active solutions
- Setup checklist from real completeness signals (not arbitrary defaults)
- Quick actions gated by permissions
- Recent authorized audit activity
- Solution recommendations from saved interests / onboarding payload
- New vs established institution distinction
- Extensible `Dashboard::ContributionRegistry` (thin; permission + entitlement gated)

### ED2-04C — Institutional management
- Organisation overview/update (organisation-scoped authority only)
- School list/show/create/edit within authorized ancestry
- Campus list/show/create/edit
- Contact, country, timezone fields; school logo via protected `InstitutionalFile` + download tokens
- Audit + transactional outbox events (`institution.school.*`, `institution.campus.changed`)
- No destructive school deletion

### ED2-04D — Team & permissions
- Searchable member directory; member profile with effective permissions
- Human-readable role labels; active/suspended/revoked states
- Invitation create/history/resend/revoke (local SMS recorded; external dispatch off)
- Suspend/restore via `Team::MembershipManager` (no self-suspend; ownership protection; revoked restore fail-closed)
- Privileged ownership/financial/step-up operations remain fail-closed with clear UI copy

### ED2-04E — Solutions marketplace + entitlements
- Canonical 12 commercial solutions via `Solutions::Catalogue` (Core/Konect excluded as commercial SKUs)
- Distinguishes planned / interest / entitlement / not available to purchase
- Interest toggle never creates `SolutionEntitlement`
- `Entitlements::Gate` fail-closed for solution domains; catalogue browse is Core (`billing.subscription.read`)
- Demo entitlement fixtures for core-only, timetable-only, multi-solution, expired finance, etc.

---

## Architecture notes

| Area | Implementation |
|---|---|
| Shell | `layouts/workspace.html.erb` + `workspace_shell_controller.js` + `edusentrix-workspace.css` |
| Navigation | `Navigation::Registry` |
| Dashboard | `Workspace::DashboardPresenter` + `Dashboard::ContributionRegistry` |
| Institutions | `Institutions::SchoolCreator`, `SchoolUpdater`, `CampusManager` |
| Team | `Team::MembershipManager` + existing invitation services |
| Entitlements | `Entitlements::Gate` + `Solutions::Catalogue` |
| Events | `Events::SyncContract` extended for institution school/campus events |

---

## Database migrations

`db/migrate/20261208250000_ed2_04_institutional_workspace.rb`

- Schools: contact fields, branding preferences, solution_interests, logo_institutional_file_id
- Campuses: contact/address fields
- Organisations: contact fields, preferences
- Expanded `solution_entitlements` allowed keys for the 12 solutions (+ commercial)

Applied to development and test databases. Existing demo/persona data preserved (no truncate).

---

## Documentation updates

- Finance accounts requirement → `docs/specs/ED2_FINANCIAL_ENGINE_SPEC.md` §8 (ED2-08; not implemented here)
- Shared institutional record boundary → `docs/architecture/ED2_SHARED_INSTITUTIONAL_RECORDS.md`
- Roadmap + decision ledger updated (ED2-02 local closure, ED2-03 functional acceptance, DEP-01B/C deferred, ED2-04A–E review)

---

## Security & regression results

| Check | Result |
|---|---|
| Rails suite (test DB) | **235 runs, 1081 assertions, 0 failures, 0 errors, 2 skips** |
| Skips (2) | `AuthOnboardingBrowserTest`, `SelectGeometryBrowserTest` — Selenium cannot resolve DNS (`8.8.8.8:53` EPERM) in this agent sandbox. **Not product defects.** Same skips class as DEP-01A browser skips. |
| Brakeman | **0 warnings** (`bundle exec brakeman` without `--ensure-latest` network gate) |
| bundler-audit | **Tracked ViewComponent GHSA-8qw7-6phv-7q6p** (3.27.0) — preserved; deploy gate unchanged |
| Design tokens | **OK (no drift)** |
| Asset compilation | Tailwind build + production precompile path exercised |
| External SMS / hosted deploy | **Not activated** |

### Skipped-test investigation (DEP-01A carry-forward)

| Test | Reason | Impact |
|---|---|---|
| Auth onboarding browser flow | Chromedriver/Selenium DNS blocked in sandbox | Manual / Dev Lab + non-browser integration coverage remains |
| Select geometry browser | Same driver/DNS restriction | Design Studio M1 geometry still tracked under ED2-01B |

---

## Screenshots

Stored under `docs/acceptance/ED2-04A-E/`:

- `workspace-dashboard-desktop.png`
- `workspace-dashboard-mobile-390.png`
- `workspace-solutions-desktop.png`

Browser verification used Dev Lab persona **Ama School Owner** / Sunrise Academy at desktop (~1440px) and ~390px mobile widths. After Tailwind rebuild, ensure `bin/rails tailwindcss:build` (or `bin/dev`) so workspace CSS is live — stale `public/assets` digests can temporarily omit shell styles.

---

## Exact local application URLs

| Surface | URL |
|---|---|
| Workspace home | http://127.0.0.1:3000/workspace |
| Organisation | http://127.0.0.1:3000/workspace/organisation |
| Schools | http://127.0.0.1:3000/workspace/schools |
| Campuses | http://127.0.0.1:3000/workspace/campuses |
| Team | http://127.0.0.1:3000/workspace/team |
| Invitations | http://127.0.0.1:3000/workspace/invitations |
| Solutions | http://127.0.0.1:3000/workspace/solutions |
| Notifications | http://127.0.0.1:3000/workspace/notifications |
| Task centre | http://127.0.0.1:3000/workspace/tasks |
| Context switcher | http://127.0.0.1:3000/institutional_context |
| Dev Lab personas | http://127.0.0.1:3000/dev-lab/personas |

Staging rehearsal (`:13000`) was not rebuilt for this checkpoint.

---

## HOW TO TEST (concise)

1. Ensure Docker Postgres + `DATABASE_URL` to development; run `bin/rails db:migrate` and `bin/rails tailwindcss:build` (or `bin/dev`).
2. `DEV_LAB_ENABLED=true` → open Dev Lab → **Use session** for **Ama School Owner**.
3. Confirm shell nav, dashboard counts, checklist, and role label.
4. Edit school profile / campus; upload logo; confirm audit activity updates.
5. Invite teammate (local delivery inspection in Dev Lab); open Team member permissions.
6. Open Solutions — confirm 12 cards, Planned + “Not available to purchase”, entitlements badges where seeded; toggle interest without creating entitlements.
7. Switch to Teacher / Parent personas — confirm restricted nav and denied campus management.
8. Optional: `DATABASE_URL=.../edusentrix_rails_test bin/rails test`.

---

## Remaining limitations

- Shared people/academic workflows (**ED2-04F**) not implemented — no student/teacher CRUD surfaces yet
- Solution modules themselves remain **planned** (no Timetable/Finance operational UI)
- Commercial pricing/checkout/activation (**ED2-06**) not started
- Financial accounts models (**ED2-08**) documented only
- O-02 step-up / ownership transfer / financial authority changes remain fail-closed
- External SMS/email dispatch disabled
- Hosted staging (**ED2-DEP-01B/C**) deferred
- ViewComponent advisory still tracked
- Agent-environment browser Selenium skips; prefer Dev Lab for visual confirmation
- After asset precompile, delete/refresh `public/assets` digests or rebuild Tailwind so shell CSS is not stale

---

## GO / NO-GO

| Gate | Recommendation |
|---|---|
| Owner review of ED2-04A–E | **Ready** |
| ED2-04F–G (people & academic structure) | **GO after owner acceptance** |
| ED2-DEP-01B external provision | **NO-GO** until after ED2-04 (owner deferral) |
| Real SMS / commercial activation | **NO-GO** |

**Stop for consolidated owner review. Do not begin ED2-04F–G without authorization.**
