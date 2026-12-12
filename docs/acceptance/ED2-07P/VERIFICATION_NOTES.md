# ED2-07P verification notes

## Automated (final)

- Full suite after matrix sync + context-switch fixes: **498 runs / 5062 assertions / 0 failures / 0 errors / 0 skips**
- Brakeman: **0 warnings**
- Design tokens: OK
- Tailwind build: OK
- bundler-audit: ViewComponent GHSA retained (medium)

## Browser (owner-managed `bin/dev`)

Captured under this folder:

| File | Coverage |
|---|---|
| `family-restricted.png` | Guardian portal security-blocked disposition |
| `owner-dashboard.png` | School owner home |
| `admin-dashboard.png` | Operations overview |
| `teacher-dashboard.png` | Teaching overview + empty assignments |
| `context-switcher.png` | Multi-membership institutional picker |
| `staff-directory-empty.png` | Staff empty + records ≠ login |

## Defects fixed during final verification

1. Institutional context workspace chrome (`current_school` NameError) — soft helpers + nil-safe sidebar.
2. Guardian-primary context switch now lands on `/family`.

Do not seed the development database.
