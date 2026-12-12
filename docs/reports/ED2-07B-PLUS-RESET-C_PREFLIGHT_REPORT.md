# ED2-07B+ RESET-C — Final Database Cleanup Preflight

**Date:** 2026-12-11  
**Mode:** Read-only preflight (no destructive migration executed in this checkpoint)  
**Owner DB:** `postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development` (OrbStack)  
**Related report:** `docs/reports/ED2-07B-PLUS-RESET_REMOVAL_REPORT.md`  
**Evidence:** `docs/acceptance/ED2-07B-PLUS-RESET/`

---

## Critical status note (honesty)

At the time of this preflight:

| Check | Result |
|-------|--------|
| Pending migrations on owner DB (`55432`) | **None** (`db:migrate:status` shows all `up`, including reset) |
| `school_day_*` tables present | **No** (0 tables) |
| `timetable_calendars.school_day_structure_id` present | **No** |
| `schema_migrations` includes `20261211140000` | **Yes** |

The RESET drop migration was applied to the owner-managed OrbStack database in the prior session after `ActiveRecord::PendingMigrationError` blocked the app. A pre-migrate backup exists (see §3).

This RESET-C preflight does **not** re-run the destructive migration. It inventories what the migration does, what was at risk, verification already completed, and the commands that would apply if the schema were still pending.

If the owner intends a ceremonial re-apply: that is only possible after restore from backup (schema currently already cleaned).

---

## 1. Database removal inventory

### Migration

| Field | Value |
|-------|-------|
| Filename | `db/migrate/20261211140000_ed2_07bp_reset_drop_school_day.rb` |
| Version | `20261211140000` |
| Class | `Ed207bpResetDropSchoolDay` |
| Rails | `ActiveRecord::Migration[8.0]` |
| Reversible? | **No** — `down` raises `ActiveRecord::IrreversibleMigration` |

### Exact columns removed

| Table | Column | Type |
|-------|--------|------|
| `timetable_calendars` | `school_day_structure_id` | `uuid` (nullable) |

### Exact foreign keys removed

| From | To | Notes |
|------|----|-------|
| `timetable_calendars.school_day_structure_id` | `school_day_structures.id` | Removed before column drop |

Table-internal FKs (dropped with their tables):

- `school_day_activities.revision_id` → `school_day_revisions`
- `school_day_assignments.structure_id` → `school_day_structures`
- `school_day_date_exceptions.structure_id` → `school_day_structures`
- `school_day_guided_sessions.draft_revision_id` → `school_day_revisions`
- `school_day_guided_sessions.structure_id` → `school_day_structures`
- `school_day_insight_dismissals.revision_id` → `school_day_revisions`
- `school_day_revisions.structure_id` → `school_day_structures`

Indexes and check constraints on those tables are removed with `drop_table`.

### Exact tables dropped (order in migration)

1. `school_day_insight_dismissals`  
2. `school_day_activities`  
3. `school_day_date_exceptions`  
4. `school_day_assignments`  
5. `school_day_guided_sessions`  
6. `school_day_revisions`  
7. `school_day_structures`  
8. `school_day_templates`

### Record counts at last pre-drop inventory (owner DB)

Source: `docs/acceptance/ED2-07B-PLUS-RESET/data/owner-db-counts-before-authorized-migrate.txt`

| Object | Count before drop |
|--------|------------------:|
| `school_day_structures` | 1 |
| `school_day_revisions` | 1 |
| `school_day_activities` | 0 |
| `school_day_assignments` | 0 |
| `school_day_guided_sessions` | 15 |
| `school_day_templates` | 5 |
| `school_day_date_exceptions` | 0 |
| `school_day_insight_dismissals` | 0 |
| calendars with `school_day_structure_id` | 0 |
| `timetable_versions` | 0 |
| versions with `school_day` in `input_snapshot` | 0 |

Included guided session: `718c9214-0886-40ce-998c-7d3530ad061e` (`in_progress`).

### Dependencies on unrelated school / timetable records

| Dependency | Assessment |
|------------|------------|
| Schools / orgs / campuses / users | **Not dropped.** School Day tables held FKs *to* institutional rows; dropping School Day does not delete institutions. |
| `timetable_calendars` | Only optional `school_day_structure_id` removed. Calendar rows remain. Pre-drop: **0** calendars linked. |
| `timetable_time_slots`, lesson requirements, rooms, availability | Untouched. |
| `timetable_versions.input_snapshot` | Untouched. Pre-drop: **0** versions; no historical School Day JSON on this DB. |

### Historical scheduling snapshot implications

- Pre-drop: no `timetable_versions` rows; no snapshot rewrite required.  
- If future restored DBs contain old snapshots with `"school_day_structures"`, those JSON blobs remain opaque archival content; active code no longer requires School Day tables to interpret them for new work.

### Scope confirmation

Removal targets **only** obsolete School Day-owned schema/data plus the optional Timetable FK column used solely for School Day linkage. No commercial, identity, communications, or core institutional tables are in the migration.

---

## 2. Pending migrations

**Owner-managed development database (`55432`) — current:**

```
needs_migration? = false
```

All migrations through `20261211140000 Ed2 07bp reset drop school day` are **`up`**.

| Category | Status |
|----------|--------|
| School Day removal `20261211140000` | Already applied |
| Unrelated pending migrations | **None** |

No authorization is requested for unrelated migrations (none pending).

---

## 3. Data protection

### Backup already taken (prior session)

| Field | Value |
|-------|-------|
| File | `/Users/josephelormsegbefia/edusentrix_rails_development_pre_ed2_07bp_reset_20261211T141413.dump` |
| Format | PostgreSQL custom (`pg_dump --format=custom`) |
| Size | ~411K |
| Verification | `pg_restore --list` shows all eight `school_day_*` tables present in the dump |

### Exact backup commands (for a fresh timestamped backup before any future destructive work)

```bash
OWNER_URL="postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development"
STAMP=$(date +%Y%m%dT%H%M%S)
BACKUP="$HOME/edusentrix_rails_development_pre_ed2_07bp_reset_${STAMP}.dump"

pg_dump --format=custom --file="$BACKUP" "$OWNER_URL"
ls -lh "$BACKUP"
pg_restore --list "$BACKUP" | rg 'school_day_|TABLE DATA public (schools|timetable_)'
```

### Restore procedure

```bash
OWNER_URL="postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development"
BACKUP="$HOME/edusentrix_rails_development_pre_ed2_07bp_reset_20261211T141413.dump"

# Stop app writers first (owner-managed). Then:
pg_restore --clean --if-exists --no-owner --dbname="$OWNER_URL" "$BACKUP"
```

### Expected data-loss scope (when drop runs)

- All rows in the eight `school_day_*` tables (structures, revisions, activities, assignments, exceptions, guided sessions including `718c9214-…`, templates, insight dismissals).  
- Column `timetable_calendars.school_day_structure_id` (was unused: 0 non-null).  
- **Not** lost: organisations, schools, campuses, users, academic years/classes/subjects, timetable calendars/slots/versions (aside from the FK column), commercial/comms data.

### Irreversibility

- Migration **`down` is irreversible**.  
- `bin/rails db:rollback` **cannot** restore deleted School Day records.  
- Recovery path is **restore from `pg_dump` backup only**.

Also documented in: `docs/acceptance/ED2-07B-PLUS-RESET/data/BACKUP_RESTORE.md`

---

## 4. Regression verification (already executed during RESET)

### Isolated migration rehearsal

| Step | Result |
|------|--------|
| DB `edusentrix_rails_reset_rehearsal` + `db:migrate` | Drop migration succeeded (`gates/isolated-migrate.log`) |
| Post-migrate `school_day%` tables | 0 |
| Fresh DB `edusentrix_rails_reset_fresh` + `db:schema:load` | 0 School Day tables (`gates/fresh-school-day-tables.txt`) |
| `db/schema.rb` after dump | No active `school_day_*` tables/columns |

### Automated tests

| Suite | Runs | Assertions | Failures | Errors | Skips | Evidence |
|-------|-----:|-----------:|---------:|-------:|------:|----------|
| Focused RESET | 7 | 31 | 0 | 0 | 0 | `gates/focused-tests.log` |
| Full Rails suite | **506** | **5113** | **0** | **0** | **0** | `gates/full-rails-test.log` |

### Checklist

| Check | Completed? | Notes |
|-------|------------|-------|
| Full non-browser regression suite | **Yes** | 506/5113/0/0/0 |
| Browser/system tests (full Selenium suite) | **Partial** | Integration removal test green; IDE browser could not attach to isolated `:3017`; curl showed legacy School Day URL **404** |
| Dependency audit (`bundler-audit`) | **Yes** | ViewComponent GHSA-8qw7-6phv-7q6p retained (tracked) |
| Brakeman | **Yes** | 0 security warnings |
| Zeitwerk | **Yes** | All is good |
| Tailwind build | **Yes** | Done in 121ms; 0 school-day residues in build |
| Design-token consistency checks | **Not as a dedicated gate** | No separate design-token CI script executed in RESET evidence |
| Git diff checks | **Not formalized** | Working tree intentionally left uncommitted per instructions; mixed with unrelated dirty files |

### Remaining blockers / risks

1. **Schema already cleaned on owner DB** — further “apply removal migration” is a no-op unless restored first.  
2. **ViewComponent advisory** remains (unrelated).  
3. **Local Postgres `:5432`** may also have received an earlier mistaken migrate during troubleshooting; owner app uses **`:55432`**. Prefer always setting `DATABASE_URL` explicitly.  
4. **Full browser/system suite** was not re-run end-to-end in a headed browser against owner `:3000` after migrate.  
5. **No commit/push/deploy** performed (per instructions).

---

## 5. Final execution instructions (owner)

Because the drop is **already applied** on `55432`, steps 3–5 below are for documentation / recovery rehearsal. For current DB, use **verification-only** steps.

### A. If schema were still pending (reference)

```bash
# 1) Backup
OWNER_URL="postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development"
STAMP=$(date +%Y%m%dT%H%M%S)
BACKUP="$HOME/edusentrix_rails_development_pre_ed2_07bp_reset_${STAMP}.dump"
pg_dump --format=custom --file="$BACKUP" "$OWNER_URL"

# 2) Verify backup
ls -lh "$BACKUP"
pg_restore --list "$BACKUP" | rg 'TABLE public school_day_'

# 3) Apply authorized removal migration ONLY
cd /Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-rails
DATABASE_URL="$OWNER_URL" bin/rails db:migrate:up VERSION=20261211140000
# or: DATABASE_URL="$OWNER_URL" bin/rails db:migrate

# 4) Restart owner-managed development server (owner action only)

# 5) Verify School Day schema gone
psql "$OWNER_URL" -c "SELECT tablename FROM pg_tables WHERE tablename LIKE 'school_day%';"
psql "$OWNER_URL" -c "SELECT column_name FROM information_schema.columns WHERE table_name='timetable_calendars' AND column_name LIKE '%school_day%';"
DATABASE_URL="$OWNER_URL" bin/rails db:migrate:status | rg '20261211140000'

# 6) Verify unrelated data intact
psql "$OWNER_URL" -c "
SELECT 'organisations' t, count(*)::text FROM organisations
UNION ALL SELECT 'schools', count(*)::text FROM schools
UNION ALL SELECT 'campuses', count(*)::text FROM campuses
UNION ALL SELECT 'users', count(*)::text FROM users
UNION ALL SELECT 'academic_years', count(*)::text FROM academic_years
UNION ALL SELECT 'class_sections', count(*)::text FROM class_sections
UNION ALL SELECT 'timetable_calendars', count(*)::text FROM timetable_calendars
UNION ALL SELECT 'timetable_versions', count(*)::text FROM timetable_versions;
"
```

### B. Current DB — verification only (recommended now)

```bash
OWNER_URL="postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development"

# Confirm no pending migrations
DATABASE_URL="$OWNER_URL" bin/rails db:migrate:status | rg 'down|20261211140000'

# Confirm School Day schema absent
psql "$OWNER_URL" -c "SELECT tablename FROM pg_tables WHERE tablename LIKE 'school_day%';"
# expect 0 rows

psql "$OWNER_URL" -c "SELECT column_name FROM information_schema.columns WHERE table_name='timetable_calendars' AND column_name LIKE '%school_day%';"
# expect 0 rows

# Confirm institutions / academics still present (spot check)
psql "$OWNER_URL" -c "SELECT count(*) AS schools FROM schools; SELECT count(*) AS class_sections FROM class_sections;"
```

Current spot-check after prior apply: organisations **5**, schools **7**, campuses **7**, users **17**, academic_years **1**, class_sections **13**, subjects **12**, timetable_calendars **0**, timetable_versions **0**.

### C. Existing backup for restore if needed

```bash
BACKUP="$HOME/edusentrix_rails_development_pre_ed2_07bp_reset_20261211T141413.dump"
pg_restore --list "$BACKUP" | head
# full restore only if owner explicitly requests recovery of School Day rows
```

---

## Preflight conclusion

| Question | Answer |
|----------|--------|
| Is the removal migration scoped only to obsolete School Day schema? | **Yes** |
| Are there unrelated pending migrations needing separate auth? | **No** |
| Is rollback sufficient to recover data? | **No** — backup restore only |
| Isolated rehearsal + regression gates? | **Yes** (suite green; browser partial) |
| Should destructive migrate run again now? | **No** — already applied; awaiting any further owner instruction |
| Replacement School Day / commit / push / deploy / server restart by agent? | **Not done** |

**Waiting for explicit owner authorization** for any further destructive DB action (e.g. restore+re-migrate ceremony, or additional cleanup). This preflight did not execute a destructive migration.
