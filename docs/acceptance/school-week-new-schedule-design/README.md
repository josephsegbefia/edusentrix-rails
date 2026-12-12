# New schedule page redesign

Review URL: http://127.0.0.1:3000/workspace/school_week/schedules/new

The page now follows the existing academic form and School Week conventions:
shared PageHeader and Card surfaces, grouped details/days/lesson-time sections,
searchable education levels, compact weekday choices, aligned time controls,
and a separated Cancel / Continue to editor footer. The supporting preview shows
hours, lesson count, transitions and remaining time above a quieter shared timeline.
No new component library, scheduling service, migration or dependency was added.

Existing shared components reused: PageHeader, Card, TextField, Checkbox,
MultiSelect, Select, SelectionGroup, Button, TimePicker, Alert, Icon and
ScheduleTimeline. The shared selector search field received an accessible name.
All new page styling is scoped to `.es-schedule-create` and uses canonical tokens.

## Rendered verification

Before and after captures exist at 1440×1000, 1280×900, 768×1024 and 390×844.
All four final layouts have no document horizontal overflow. Tablet and mobile
stack the preview after the form actions. Keyboard focus, labelled inputs,
regular/flexible mode changes, invalid-time warning clearance, and draft creation
were exercised using headless Chrome and isolated test records.

- `after-desktop.png`, `after-laptop.png`, `after-tablet.png`, `after-mobile.png`
- `invalid-time.png`, `corrected-time.png`, `keyboard-focus.png`
- `created-draft-editor.png`
- `design-evidence.json`: design constraints, reference files and observations
- `browser_walkthrough.rb`: reproducible isolated browser walkthrough

## Exact results

- Final page walkthrough: **1 run, 12 assertions, 0 failures/errors/skips**.
- Existing School Week integration + visual browser regression: **7 runs,
  38 assertions, 0 failures/errors/skips**.
- Shared selector/selection-card + School Week integration: **15 runs,
  63 assertions, 0 failures/errors/skips**.
- Tailwind build: passed.
- JavaScript syntax check: passed.
- Design evidence checker: passed; rendered screenshots were also inspected.
- Scoped stylesheet/view whitespace review: no introduced whitespace errors.
- Shared SelectComponent lint reports four existing array-spacing offenses on
  unchanged lines (120 and 365); the added search label has no lint finding.

The connected development browser was signed out, so its supplied URL redirected
to sign-in. Functional and visual checks ran against the test database, not the
owner's development data. Existing browser evidence overwritten by the regression
suite was restored from a pre-run copy. No owner processes were restarted and
nothing was committed, pushed or deployed.

Reproduce the page walkthrough from the repository root:

```sh
RAILS_ENV=test TEST_DATABASE_URL=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_test PARALLEL_WORKERS=1 BOOTSNAP_CACHE_DIR=/private/tmp/schedule-design-bootsnap ruby -Itest docs/acceptance/school-week-new-schedule-design/browser_walkthrough.rb
```

Width follow-up: removed the page-specific 76rem maximum. The page now uses the
shared workspace width. Browser measurements at 1920, 1440, 1280, 768 and 390px
confirm both edges align within 1px. Width walkthrough: 1 run, 23 assertions,
0 failures/errors/skips. See `after-wide.png` and `width-check.log`.

Day-card refinement: centred flex alignment, label and checkbox at opposite ends,
canonical medium corners, a single selected border without the extra ring or hover
shadow, and a softer violet fill. Changes are scoped to the operating-day group.
Rendered at 1920, 1440, 1280, 768 and 390px; whole-card click and keyboard Space
toggling passed. Walkthrough: 1 run, 25 assertions, 0 failures/errors/skips.
See `days-wide.png`, `days-mobile.png` and `day-card-check.log`.

Day-preview refinement: a clear start/end panel, larger lesson and teaching totals,
shared TimeAllocation bar, a compact timeline with readable durations, and a
separate guidance footer. The timeline remains keyboard-scrollable and uses
semantic labels for teaching and reserved transitions. Shared ScheduleTimeline
now supports an opt-in `duration_only` presentation; existing callers retain
their original metadata.

The preview display distinguishes confirmed transition reserves between two
teaching intervals from time left to plan. This uses existing FreeTimeAdvisor
gap classifications and does not change scheduling services or persistence.
Five-minute transitions: 320 teaching + 35 between lessons + 35 left to plan =
390 minutes. Flexible availability is labelled Available, rather than teaching.

Final preview walkthrough: 1 run, 26 assertions, 0 failures/errors/skips at all
five screen widths. School Week integration: 6 runs, 33 assertions, no
failures/errors/skips. Tailwind and Ruby syntax passed. See
`preview-with-transitions-mobile.png`, `preview-flexible.png`,
`preview-browser-results.log`, `preview-integration-results.log`, and
`preview_walkthrough.rb`.
