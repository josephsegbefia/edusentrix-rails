# ED2-03-H1-04 — Confirmation Button State Correction

**Date:** 2026-12-08  
**Status:** Complete  
**Constraints honored:** No provisioning logic changes; no deploy; existing records preserved

---

## Root cause

`Ui::ButtonComponent` rendered primary submit buttons with both:

1. the native `disabled` attribute, and  
2. a sticky CSS class `is-disabled`

`onboarding-review` Stimulus only toggled the **`disabled` property** when the confirmation card changed. Selecting confirmation cleared `disabled` (so the click submitted) but left **`is-disabled`**, which applies `opacity: 0.5` on `.es-btn--primary` — the pale violet look that still behaved as enabled.

---

## Fix

| Area | Change |
|---|---|
| `Ui::ButtonComponent` | Stop emitting sticky `is-disabled` on real `<button>` elements (native `:disabled` is enough). Keep `aria-disabled` when disabled. |
| `onboarding_review_controller.js` | Sync `disabled`, `is-disabled`, `aria-disabled`, and loading class together; allow confirmation radio to uncheck; block duplicate continue submits; show “Creating workspace…” loading state. |
| `edusentrix.css` | Enabled primary stays solid `#6D28D9` / white; disabled primary uses muted brand mix (not opacity-on-solid alone); loading keeps solid brand + progress cursor; focus-visible ring preserved. |

Server-side confirmation enforcement in `Onboarding::Wizard` is unchanged.

---

## Behaviour matrix

| State | Interactive | Visual |
|---|---|---|
| Unconfirmed | `disabled` | Muted violet, `not-allowed` |
| Confirmed | enabled | Solid `#6D28D9`, white text, pointer |
| Deselected | disabled again | Returns to muted |
| Submitting | disabled + loading | Solid brand + spinner label |
| Failure re-render | connect() re-syncs | Matches confirmation |

Live check (Screenshot Owner · review step): after confirm → `background: rgb(109, 40, 217)`, `color: rgb(255,255,255)`, `disabled: false`. After deselect → `disabled: true` with muted styling.

---

## Screenshots

`docs/reports/screenshots/ed2-03-h1/`

- `review_button_unconfirmed_disabled.png` / `review_cta_disabled.png` — muted CTA  
- `review_button_confirmed_enabled.png` / `review_cta_enabled.png` — solid brand CTA  

---

## Regression tests

```text
bin/rails test \
  test/components/ui/button_component_test.rb \
  test/integration/onboarding_review_button_test.rb \
  test/services/onboarding/wizard_resume_test.rb

14 runs, 43 assertions, 0 failures, 0 errors, 0 skips
```

New coverage: button no longer ships sticky `is-disabled`; review page disabled/enabled HTML; wizard still rejects unconfirmed continue.

