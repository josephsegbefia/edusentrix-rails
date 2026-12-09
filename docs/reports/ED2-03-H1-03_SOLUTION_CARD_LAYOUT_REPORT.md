# ED2-03-H1-03 — Solution Selection Card Layout Correction

**Date:** 2026-12-08  
**Scope:** Vertical stacked selection-card variant for solution interests; wider onboarding panel; equal card heights; responsive grid  
**Status:** Complete — ready for owner visual retest  
**Constraints honored:** No auth/authorization/provisioning changes; no DB reset; no deploy; no ED2-04; illustrations and existing drafts preserved

---

## What changed

| Item | Result |
|---|---|
| Stacked selection-card layout | `Ui::SelectionCardComponent` supports `layout: :stacked` — icon top-left, indicator top-right, title/description full width below |
| Horizontal variant preserved | Default remains `:horizontal`; institutional structure + review confirmation still use it |
| Interests wiring | Solution interests use `layout: :stacked`, `columns: 2`, `show_count: true` |
| Panel width | Onboarding shell ≥1100px uses `minmax(35rem, 40rem)` (~560–640px); measured **640px** panel / **595px** form at 1280px |
| Card padding / gaps | Card body padding **18px**; grid gap **16px** |
| Equal heights | Stacked cards `min-height: 10rem` + `grid-auto-rows: 1fr` — all six cards **160px** at desktop |
| Container-aware grid | `@container selection-group (min-width: 28rem)` → 2 columns; falls to 1 column when narrow (verified at 390px) |
| Copy trim | Interests lead: “Optional. Choose any to explore — no subscriptions, trials, or charges.” Duplicate progress title remains hidden |
| Accents / a11y | Violet selected borders, lavender soft backgrounds, native checkbox semantics + count label preserved |

---

## Before / after screenshots

Path: `docs/reports/screenshots/ed2-03-h1/`

| Viewport | Before | After |
|---|---|---|
| Desktop ~1280 | `onboarding_interests_before.png` | `onboarding_interests_after_desktop_1280.png` |
| Tablet 834 | — | `onboarding_interests_after_tablet_834.png` |
| Mobile 390 | — | `onboarding_interests_after_mobile_390.png` |
| Structure (horizontal preserved) | `onboarding_structure.png` | `onboarding_structure_horizontal_preserved.png` |

### Measured layout (live browser)

| Check | Result |
|---|---|
| Desktop 1280 — stacked + 2-col | Yes — body `grid-template-columns: 1fr`; icon above copy; indicator top-right |
| Desktop panel width | 640px (within 560–640) |
| Equal card heights | 160 / 160 / 160 / 160 / 160 / 160 |
| Tablet 834 — 2-col | `366px 366px`, gap 16px |
| Mobile 390 — 1-col | Single `304px` track |
| Structure horizontal | `es-selection-card--horizontal`, 3-column body (`icon | copy | indicator`) |

---

## Interaction verification (Screenshot Owner · +233241888001)

| Behaviour | Result |
|---|---|
| Select Timetable + Finance | Count → **2 selected**; violet selected styles |
| Deselect Finance | Count → **1 selected** |
| Select Academics (focus + activate) | Count → **3 selected** |
| Continue save | Draft `solution_interests.interests` = `["timetable","finance","academics"]` |
| Sign out / sign in / reopen interests | **3 selected** restored from draft |
| Structure step | Horizontal cards unchanged |

---

## Focused regression tests

```text
bin/rails test \
  test/components/ui/selection_card_component_test.rb \
  test/integration/onboarding_h1_routing_test.rb \
  test/services/onboarding/wizard_resume_test.rb

15 runs, 74 assertions, 0 failures, 0 errors, 0 skips
```

Selection card suite alone: **4 runs, 11 assertions** (includes stacked header + horizontal default).

---

## Data preservation

| Record | State |
|---|---|
| Screenshot Owner draft | At **review**; interests saved; not provisioned |
| Daniel Osei draft | Remains at **solution_interests** (unfinished; not rewound) |
| Illustrations | `hero-community` onboarding visual unchanged; aspect ratio preserved |
| Auth / provisioning | Untouched |

---

## Files touched (this corrective)

- `app/components/ui/selection_card_component.rb` — stacked body structure  
- `app/components/ui/selection_group_component.rb` — `layout` passthrough + `es-selection-group--layout-*`  
- `app/assets/stylesheets/edusentrix-advanced.css` — stacked CSS, equal heights, container grid  
- `app/assets/stylesheets/edusentrix-auth.css` — wider onboarding panel  
- `app/views/onboarding/show.html.erb` — interests stacked; structure horizontal; trimmed lead  
- `test/components/ui/selection_card_component_test.rb` — stacked + default horizontal coverage  

---

## Out of scope (unchanged)

- ED2-04 / DEP-01  
- Commit / deploy / live SMS  
- Database reset  
- Authentication, authorization, institutional provisioning logic  
