# ED2 — Design Studio guide

## URL
`http://127.0.0.1:3001/design-studio` (local bind on `127.0.0.1:3001`)

## Access control
Enabled when `!Rails.env.production?` **or** `DESIGN_STUDIO_ENABLED=true`.
Production default: **disabled** (`404`).

## Startup (local ED2-01A + ED2-01B)

Isolated disposable Postgres (example):

```bash
docker run -d --name edusentrix-rails-pg-dev \
  -e POSTGRES_USER=edusentrix -e POSTGRES_PASSWORD=edusentrix \
  -e POSTGRES_DB=edusentrix_rails_development -p 127.0.0.1:55432:5432 postgres:16-alpine

export DATABASE_URL=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development
bin/rails design_tokens:generate
bin/rails design_tokens:check
bin/rails tailwindcss:build
bundle exec puma -b tcp://127.0.0.1:3001 -e development
```

Open `/design-studio`. Prefer port **3001** if 3000 is occupied.

## Sections

| Section | Path | Content |
|---|---|---|
| Overview | `/design-studio` | Foundation summary |
| Foundations | `/design-studio/foundations` | Tokens, colour, spacing |
| Typography | `/design-studio/typography` | Type scale |
| Icons | `/design-studio/icons` | Icon catalogue |
| Components | `/design-studio/components` | ED2-01A primitives |
| **Selection** | `/design-studio/selection` | Select, combobox, multi, menus |
| **Date & time** | `/design-studio/datetime` | Pickers, ranges, zoned date-time |
| **Overlays** | `/design-studio/overlays` | Dialog, drawer, sheet, popover, tooltip |
| **Data tables** | `/design-studio/tables` | Sort, search, pagination, page select |
| **Specialized** | `/design-studio/specialized` | Phone, currency, OTP |
| **Uploaders** | `/design-studio/uploaders` | Simulated file upload |
| **Compositions** | `/design-studio/compositions` | Fictional multi-control forms |
| Playground | `/design-studio/playground` | Links and quick experiments |
| Later slices | `/design-studio/coming-soon` | ED2-01C+ placeholders |

Fixture endpoints (Studio-gated): `GET /design_studio/demo_options`, `GET /design_studio/demo_table`.

## Notes
- Simulated interactions only. No SMS/email/payments/school data.
- ED2-01B browser evidence: capture to `docs/acceptance/ED2-01B/` before owner sign-off (see completion report).
- O-09 final logo remains open — sidebar still shows provisional “E” mark.