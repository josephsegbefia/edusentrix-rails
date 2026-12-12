# ED2-07B+ RESET — Complete School Day Feature Removal Report

**Checkpoint:** ED2-07B+ RESET  
**Date:** 2026-12-11  
**Repository:** `/Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-rails`  
**Evidence root:** `docs/acceptance/ED2-07B-PLUS-RESET/`  
**Status:** Repository cleanup complete for owner review. **Owner-managed development database migrate is NOT authorized and was NOT executed.**

---

## 1. Executive summary

The previous School Day feature has been removed from active EduSentrix application code: models, services (including week setup / adaptive orchestration / legacy compat), controllers, views, Stimulus controllers, routes, permissions, capabilities, navigation, feature CSS, and exclusive tests.

Timetable foundation (ED2-07A/B) is preserved. Timetable consumers no longer instantiate School Day classes. Readiness now reports a required missing **School day foundation**, so generation/snapshot readiness cannot falsely claim readiness. Generation input schema is now `ed2-07b.3` (omits `school_day_structures`; historical snapshot JSON remains readable).

Forward migration `db/migrate/20261211140000_ed2_07bp_reset_drop_school_day.rb` was rehearsed successfully on isolated databases. The owner development database still contains School Day tables and will raise `PendingMigrationError` until the owner explicitly authorizes migrate.

No replacement School Day feature was designed or implemented. R2-C is cancelled. Superseded specs are marked historical only.

**Quality gates executed:** Zeitwerk OK · Brakeman 0 warnings · Full Rails suite **506 runs / 5113 assertions / 0 failures / 0 errors / 0 skips** · Focused RESET tests 7/31 green · ViewComponent GHSA retained (tracked).

---

## 2. Pre-removal dependency inventory

### Exclusive (removed)

| Area | Paths |
|------|-------|
| Models | `app/models/school_day/*` (8) |
| Services | `app/services/school_day/**` including `week_setup/*` |
| Timetable adapter | `app/services/timetable/school_day_inputs.rb` |
| Controllers / views / helper | `app/controllers/workspace/school_day/**`, `app/views/workspace/school_day/**`, `app/helpers/workspace/school_day_helper.rb` |
| JS | `app/javascript/controllers/school_day_*.js` (6) |
| Tests | `test/services/school_day/**`, integration `school_day_*` (except new removal test), `test/support/school_week_fixture.rb`, `test/services/timetable/school_day_inputs_test.rb` |
| Script | `script/verify_school_week_r2c.rb` |

### Shared consumers (disconnected)

| Consumer | Change |
|----------|--------|
| `Timetable::Calendar` | Removed `belongs_to :school_day_structure` + validation |
| `Timetable::ConfigurationReadiness` | Periods from time slots only; required `school_day` foundation check = missing |
| `Timetable::ConfigurationValidator` | Removed SchoolDayInputs / StructureValidator branch |
| `Timetable::GenerationInputBuilder` | Schema `ed2-07b.3`; no `school_day_structures` payload |
| Navigation / permissions / capabilities / routes / timetable overview | School Day entries removed |

### Database (exclusive)

Tables: `school_day_activities`, `school_day_assignments`, `school_day_date_exceptions`, `school_day_guided_sessions`, `school_day_insight_dismissals`, `school_day_revisions`, `school_day_structures`, `school_day_templates`  
Shared column: `timetable_calendars.school_day_structure_id` (+ FK)

### Owner DB counts (read-only, before authorized migrate)

See `docs/acceptance/ED2-07B-PLUS-RESET/data/owner-db-counts-before-authorized-migrate.txt`:

| Table / metric | Count |
|----------------|------:|
| school_day_structures | 1 |
| school_day_revisions | 1 |
| school_day_activities | 0 |
| school_day_assignments | 0 |
| school_day_guided_sessions | 15 |
| school_day_templates | 5 |
| school_day_date_exceptions | 0 |
| school_day_insight_dismissals | 0 |
| calendars with `school_day_structure_id` | 0 |
| timetable_versions | 0 |
| versions with school_day JSON | 0 |

Target guided session **still present on owner DB**: `718c9214-0886-40ce-998c-7d3530ad061e` (`in_progress`). Will be deleted only when the owner migrates.

---

## 3–10. Components removed (summary)

### Backend

- All `SchoolDay::*` models and associations  
- Planning engine, guided questionnaire, week setup orchestrator/adaptive flow/question catalog/legacy compat, day composer, double-period, operating window, effective resolver, validators, lifecycle, templates, insights  
- Controllers/routes under `/workspace/school_day`  
- Permissions: `school_day.structures.read|manage`, `templates.manage`, `assignments.manage`, `revisions.approve`, `insights.read`  
- Capabilities: `core.school_day.design`, `core.school_day.insights`

### Frontend

- All School Day views/partials (manual designer, guided/week designer, templates, assignments)  
- Navigation item “School day”  
- Timetable overview link/note rewritten to truthful RESET messaging  
- Stimulus controllers and School Day / week-setup CSS in `edusentrix-cards.css`  
- Tailwind rebuild cleared compiled `school-day` / `week-setup` class residues (`gates/tailwind-build.log`)

### Database migration

- `db/migrate/20261211140000_ed2_07bp_reset_drop_school_day.rb`  
- Historical create migrations retained: `20261211040000_*`, `20261211083000_*`  
- `db/schema.rb` dumped from isolated migrated DB — **no active `school_day_*` tables/columns**

---

## 11–13. Forward migration & isolated rehearsal

**Migration:** drops FK + `timetable_calendars.school_day_structure_id`, then drops all eight `school_day_*` tables. `down` raises `IrreversibleMigration`.

**Isolated rehearsal (executed):**

1. Created `edusentrix_rails_reset_rehearsal`  
2. `DATABASE_URL=…/edusentrix_rails_reset_rehearsal bin/rails db:migrate` — RESET migration applied (`gates/isolated-migrate.log`)  
3. Verified zero `school_day%` tables and no `school_day_structure_id` column  
4. Fresh DB `edusentrix_rails_reset_fresh` + `db:schema:load` — zero School Day tables (`gates/fresh-school-day-tables.txt`)  
5. Test DB prepared with same drop migration

**Not executed against:** owner `edusentrix_rails_development`.

---

## 14–17. Data impact & backup / restore

Affected when owner migrates: all rows in the eight School Day tables (including guided session `718c9214-…`), plus nulling/removal of any calendar FK (currently **0** calendars linked). Timetable versions: **0** today; historical snapshots with embedded `school_day_structures` JSON (if any appear later) are preserved as opaque JSON — not rewritten.

Backup/restore: `docs/acceptance/ED2-07B-PLUS-RESET/data/BACKUP_RESTORE.md`  
Rollback does **not** restore deleted rows.

---

## 18–19. Timetable integration & snapshots

- Readiness required check `school_day` → `:missing` with explicit RESET message  
- Periods depend on calendar `time_slots` only  
- Snapshot schema `ed2-07b.3`; `COMPATIBLE_WITH` includes prior `ed2-07b.1` / `ed2-07bp.*`  
- Hybrid Ruby + optional CP-SAT decision unchanged; engines not implemented  
- No fabricated opening hours / lesson durations / breaks

---

## 20–21. Shared / unrelated preserved

Preserved: Timetable domain models, commercial architecture, Modern Violet / Outfit / Source Sans 3, shared ViewComponents, shell/sidebar behaviour (minus School Day item), owner-unrelated dirty-tree UI/family/teaching work, institutional models.

---

## 22–23. Tests removed / preserved / added

**Removed:** exclusive School Day service/integration/week tests and fixtures (feature deleted).  

**Preserved/updated:** `test/services/timetable/configuration_readiness_test.rb` now asserts foundation missing + schema `ed2-07b.3` without `school_day_structures`.  

**Added:** `test/integration/workspace/school_day_removal_test.rb` — legacy routes 404, nav/timetable omit discovery, permissions/capabilities absent.

---

## 24. Exact automated results

| Gate | Result | Evidence |
|------|--------|----------|
| Focused RESET tests | 7 runs, 31 assertions, 0 failures | `gates/focused-tests.log` |
| Full Rails suite | **506 runs, 5113 assertions, 0 failures, 0 errors, 0 skips** | `gates/full-rails-test.log` |
| Zeitwerk | All is good | `gates/zeitwerk.log` |
| Routes `school_day` | none | `gates/routes-school-day.txt` (empty) |
| Brakeman | 0 warnings | `gates/brakeman.log` |
| bundler-audit | ViewComponent GHSA-8qw7-6phv-7q6p (tracked; not newly introduced) | `gates/bundler-audit.log` |
| Tailwind build | Done; 0 school-day / week-setup residues | `gates/tailwind-build.log` |
| Isolated migrate | OK | `gates/isolated-migrate.log` |

---

## 25. Browser verification

| Check | Result |
|-------|--------|
| Isolated Puma `:3017` sign-in | HTTP 200 (`browser/isolated-sign-in.html`) |
| Legacy `/workspace/school_day/structures` | HTTP **404** (`browser/legacy-school-day-structures-404.html`) |
| Authenticated nav / timetable absence | Covered by integration removal test (green) |
| Cursor IDE browser against `:3017` | **Blocked** — browser tooling could not reach the isolated host (`chrome-error://chromewebdata/`) |
| Owner `:3000` | Shows `ActiveRecord::PendingMigrationError` for RESET migration — expected until owner authorizes migrate; **do not click “Run pending migrations” without authorization** |

Owner local verification after authorized migrate + server restart:

```bash
# after backup + explicit authorization
bin/rails db:migrate
# restart owner-managed server yourself
# then confirm: no School day nav; /workspace/school_day/* 404; timetable note present; readiness school_day missing
```

---

## 26. Remaining repository references (justified)

| Reference | Justification |
|-----------|---------------|
| Historical migrations `20261211040000_*`, `20261211083000_*` | Rails migration history |
| Superseded docs under `docs/specs/ED2_SCHOOL_DAY_*`, architecture, R1/R2 reports | Traceability; bannered SUPERSEDED |
| Acceptance trees `docs/acceptance/ED2-07B-PLUS*` | Historical evidence; R2-C cancelled |
| Readiness key `"school_day"` / comments mentioning removal | Truthful missing-foundation check — not an implementation |
| Product intention notes in this report / decision ledger | Future discussion only |

Clean-slate inventory: `docs/acceptance/ED2-07B-PLUS-RESET/inventory/clean-slate.txt`

---

## 27. Documentation updated

- `docs/specs/EDUSENTRIX_V2_MASTER_SPEC.md` — checkpoint RESET / changelog 0.2.8  
- `docs/roadmap/DEVELOPMENT_ROADMAP.md` — ED2-07B+ REMOVED; RESET row; 07C blocked  
- `docs/architecture/ED2_SHARED_CAPABILITY_MATRIX.md`  
- `docs/architecture/ED2_TIMETABLE_DOMAIN_ARCHITECTURE.md`  
- `docs/specs/ED2_TIMETABLE_SPEC.md`  
- `docs/decisions/DECISION_LEDGER.md` — RESET entry  
- School Day specs/reports bannered SUPERSEDED; R2-C cancelled

---

## 28. Owner-database migration — applied (final)

**Status:** Applied to owner OrbStack development DB (`127.0.0.1:55432`) on **2026-12-11 ~14:14 GMT**.

Evidence:

- Backup: `$HOME/edusentrix_rails_development_pre_ed2_07bp_reset_20261211T141413.dump` (taken immediately before migrate attempts)
- Correct-target log: `docs/acceptance/ED2-07B-PLUS-RESET/gates/owner-db-migrate-55432.log` (mtime 2026-12-11 14:14:34 GMT)
- Closure verification: `docs/reports/ED2-07B-PLUS-RESET_CLOSURE_REPORT.md`

Final schema on owner DB: **zero** `school_day_*` tables; **no** `school_day_structure_id`; `schema_migrations` includes `20261211140000`; `needs_migration=false`.

---

## 29. Exact owner verification commands

```bash
bundle exec rails zeitwerk:check
bundle exec brakeman -q
RAILS_ENV=test bundle exec rails test
bundle exec rails routes | rg school_day   # expect no matches
rg -n "SchoolDay|school_day" app --glob '!**/builds/**'  # expect only readiness foundation check / comments
```

---

## 30. Remaining blockers and risks

1. **Owner DB migrate completed** on OrbStack `:55432` (see closure report for execution reconciliation).  
2. **Irreversible data loss** of School Day rows (recoverable only via backup dump) — including former guided session `718c9214-…`.  
3. **IDE browser** limited for authenticated flows (OTP); curl + integration removal tests cover discovery/404.  
4. **ViewComponent GHSA** remains (tracked; unrelated to RESET).  
5. **Unrelated dirty working tree** — many owner/prior changes coexist; RESET did not revert them.  
6. **No replacement School Day** — Timetable generation remains correctly blocked.

---

## Product intentions retained (historical only — not build authorization)

Simple setup · one question at a time · selectable answers · short custom inputs · named routines · week-aware setup · automatic period calculation · multiple custom activities · multiple breaks/meals · double periods · real-time guidance · understandable visuals · plain English · current EduSentrix UI standards.

---

## Completion criteria checklist

| Criterion | Status |
|-----------|--------|
| Active School Day backend removed | Done |
| Frontend / guided experiences / legacy compat removed | Done |
| Navigation + permissions removed | Done |
| Forward schema drop migration tested in isolation | Done |
| Timetable disconnected safely | Done |
| No replacement implementation | Done |
| Quality gates executed | Done |
| Owner DB migrate | **Applied** (OrbStack `:55432`, 2026-12-11) — see closure report |
| Commit / push / deploy | **Not done (per instructions)** |

**Stop condition honored:** no ED2-07C/D, no Finance, no replacement School Day design/implementation.
