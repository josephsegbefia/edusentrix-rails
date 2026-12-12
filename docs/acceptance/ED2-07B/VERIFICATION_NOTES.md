# ED2-07B verification notes

## Automated (final)

- Configuration readiness / validator / generation input builder: green
- Timetable configuration integration: green
- Full suite: **498 / 5062 / 0 / 0 / 0**
- Brakeman: **0**
- Design tokens: OK · Tailwind build: OK

## Capabilities matrix

`Capabilities::Matrix` includes `timetable.configure` and `timetable.generate` (generate not operational).

## Browser captures

| File | Coverage |
|---|---|
| `timetable-overview.png` | Planned commercial banner; 0 calendars/rooms; no Generate claim |
| `calendar-new.png` | Form loads; campus scope East/Main via `display_name`; academic year empty |

Calendar create was **not** submitted (no-fake-data).

## Access for local UI review

Timetable entitlement **or** `EDUSENTRIX_TIMETABLE_CONFIG_TEST_BYPASS=1` on the owner-managed server (test-only; does not publish commercial availability).
