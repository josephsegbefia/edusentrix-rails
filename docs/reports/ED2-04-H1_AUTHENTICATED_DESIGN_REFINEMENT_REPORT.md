# ED2-04-H1 — Authenticated Design Refinement Report

**Date:** 2026-12-08  
**Scope:** Premium authenticated application design quality correction (School Owner workspace shell, dashboard, reusable patterns, illustration separation)  
**Status:** **VISUALLY ACCEPTED by owner (2026-12-08)** — improved authenticated design direction approved  
**Follow-on:** Owner visually accepted H1 · ED2-04F–G implemented (see `ED2-04F-G_CONSOLIDATED_REPORT.md`) · commit · push · deploy · live SMS still require separate authorization  

## Owner feedback and disposition

| Feedback | Disposition |
|---|---|
| Authenticated workspace looks too basic for a premium SaaS product | Redesigned shell, dashboard, and School Owner pages with restrained Modern Violet workspace styling |
| Align with approved EduSentrix design system | Retained Plus Jakarta Sans headings, Inter body, Lucide icons, canonical tokens, light mode only |
| Remove redundant three-line sidebar control beside school name on desktop | Desktop hamburger removed; CSS-driven mobile-only menu trigger (`display:none` above 960px) |
| No marketing illustrations in authenticated app | Removed all `marketing/illustrations/*` usage from workspace views; marketing assets untouched |
| Premium cards and reusable interface components | Shared workspace CSS patterns + refined `Ui::StatCardComponent`; consistent panels/records/actions |
| Better horizontal content use | Content max width raised to `80rem` with consistent gutters and responsive grids |

## Updated application shell

- Neutral lightly tinted sidebar (`#fbfafc`) with customer-friendly section labels:
  - Overview · Your school · People · Solutions · Updates
- Single desktop collapse control retained; collapsed labels hide with `title` tooltips on links
- Institutional header: school name, human-readable role, Switch only when multiple eligible contexts exist, notification/task icon buttons with counts, avatar initials + profile dropdown (sign out)
- No duplicate institutional selectors
- Authorization-aware navigation preserved via `Navigation::Registry`

## Redesigned School Owner dashboard

- Compact branded welcome panel with next actionable setup step
- Context subtitle avoids repeating identical organisation/school names
- Four statistics cards with contextual icons, accents, labels, hints, and gated navigation
- Setup progress with real percent completion, actionable unfinished steps, and clear separation of solution **interests** from commercial activation
- Quick action cards (authorized only)
- Recommended solutions as compact responsive cards (interest ≠ subscription; unavailable not presented as purchasable)
- Humanized activity feed (`onboarding.school_provisioned` → “School workspace created”, etc.) with actor/date/resource where available

## Reusable component improvements

| Pattern | Implementation |
|---|---|
| Page header | Shared `.es-app-page-header` in workspace layout |
| Statistics card | `.es-stat-card` + `Ui::StatCardComponent` (icon/accent/href) |
| Section / panel | `.es-panel` |
| Welcome panel | `.es-welcome` |
| Setup progress | `.es-setup-progress` / `.es-setup-item` |
| Quick action | `.es-action-card` |
| Solution card | `.es-solution-card` |
| Activity feed | `.es-activity-list` / `.es-activity-item` |
| Empty state | `.es-app-empty` + application illustrations when available |
| Record rows | `.es-record-list` / `.es-record-row` |
| Profile / chrome | `.es-app-account`, `.es-app-icon-btn`, `.es-app-switch` |
| Forms / detail | `.es-input`, `.es-detail-grid` |

## Illustration asset separation

**Directory:** `app/assets/images/application/illustrations/`  
**Manifest:** `MANIFEST.md` + `ApplicationIllustrations` service  

| Key | Purpose |
|---|---|
| `school-setup-welcome` | Dashboard welcome |
| `institutional-management` | Campus/school empty accents |
| `team-invitations` | Team / invite flows |
| `empty-notifications` | Notifications empty |
| `empty-tasks` | Task centre empty |
| `empty-records` | Generic empty records |
| `setup-completion` | Setup complete accent |

Style matches the editorial hand-drawn palette (cream/lavender/peach/teal/soft blue, African educational context) but scenes are **original and distinct** from marketing artwork. Marketing library was not modified.

## Other School Owner pages refined

Overview, Organisation, Schools, Campuses, Team & permissions, Invitations, Solutions, Notifications, Task centre — shared shell, panels, record rows, detail grids, and empty states. Routes and authorization preserved.

**Bug fix during verification:** team member links used a non-existent helper; corrected to `member_workspace_team_path` (also fixed membership suspend/restore redirects).

## Desktop and mobile screenshots

Stored under `docs/reports/screenshots/ed2-04-h1/`:

| File | Notes |
|---|---|
| `before_workspace_owner.png` | Prior authenticated workspace reference |
| `after_dashboard_1440.png` | Desktop 1440 — no desktop hamburger; sidebar collapse only |
| `after_dashboard_1920.png` / `after_dashboard_1920_full.png` | Wide desktop |
| `after_dashboard_1024.png` | Tablet — sidebar retained |
| `after_dashboard_390.png` | Mobile — menu trigger only (required) |
| `after_solutions_1440.png` | Solutions centre card grid |
| `after_team_1440.png` | Team & permissions |
| `after_notifications_1440.png` | Empty notifications with app-only illustration |

**Browser checks confirmed:**

- Desktop hamburger `display: none`; mobile `display: flex`
- No marketing illustration URLs in workspace DOM
- Stat grid = 4 columns at wide desktop
- Active nav, collapse control, avatar menu present

## Functional regression results

| Check | Result |
|---|---|
| `bin/rails test test/integration/workspace_ed2_04_test.rb` | **12 runs, 47 assertions, 0 failures** |
| `bin/rails test test/components/ui/` (+ workspace) | **45 runs, 149 assertions, 0 failures** |
| `bin/rails design_tokens:check` | OK |
| `bin/rails tailwindcss:build` | OK |
| Brakeman (`bundle exec brakeman`) | **0 warnings** |
| Full suite / Selenium E2E | **Skipped** this checkpoint (focused workspace + component coverage; prior Selenium DNS/sandbox limitation remains) |
| bundler-audit | **Skipped** this pass |

## Remaining limitations

- Application illustrations are newly generated originals in the same style language; owner should confirm aesthetic fit vs Design Studio references.
- Solution commerce / purchase flows remain deferred — badges correctly say not available to purchase.
- ED2-04F–G subsequently implemented — see `ED2-04F-G_CONSOLIDATED_REPORT.md`.
- Some Dev Lab audit noise still appears in Recent activity (humanized, but demo-heavy).
- Breadcrumb component still exposes duplicate navigation landmarks in the accessibility tree (pre-existing ViewComponent structure).

## Exact owner review URLs

With `DEV_LAB_ENABLED=true` and the owner’s existing `bin/dev` on port 3000:

1. http://127.0.0.1:3000/dev-lab/personas — **Use session** for **Ama School Owner**
2. http://127.0.0.1:3000/workspace — redesigned dashboard
3. http://127.0.0.1:3000/workspace/organisation
4. http://127.0.0.1:3000/workspace/schools
5. http://127.0.0.1:3000/workspace/campuses
6. http://127.0.0.1:3000/workspace/team
7. http://127.0.0.1:3000/workspace/invitations
8. http://127.0.0.1:3000/workspace/solutions
9. http://127.0.0.1:3000/workspace/notifications
10. http://127.0.0.1:3000/workspace/tasks

**Stopped for owner visual and functional review.** No commit, push, or deploy performed.
