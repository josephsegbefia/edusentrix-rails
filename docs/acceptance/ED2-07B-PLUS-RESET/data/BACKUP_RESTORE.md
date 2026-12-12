# Owner-database backup before destructive RESET migrate

## Backup (run by owner)

```bash
pg_dump --format=custom --file="$HOME/edusentrix_rails_development_pre_ed2_07bp_reset_$(date +%Y%m%dT%H%M%S).dump" \
  postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development
```

Optional CSV export of School Day tables before drop:

```bash
psql postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development -c "\copy school_day_guided_sessions TO 'school_day_guided_sessions.csv' CSV HEADER"
# repeat for other school_day_* tables as needed
```

## Apply removal (only after explicit owner authorization)

```bash
cd /Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-rails
bin/rails db:migrate
# or: DATABASE_URL=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development bin/rails db:migrate
```

Migration: `db/migrate/20261211140000_ed2_07bp_reset_drop_school_day.rb` (irreversible).

## Restore

```bash
pg_restore --clean --if-exists --dbname=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development \
  "$HOME/edusentrix_rails_development_pre_ed2_07bp_reset_YYYYMMDDTHHMMSS.dump"
```

Rollback via `db:rollback` will **not** restore School Day data (migration raises `IrreversibleMigration`).
