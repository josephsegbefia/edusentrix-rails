# ED2-01B-M1-H1 Completion Report — Selection & Overlay Positioning Correction

**Date:** 2026-12-08  
**Status:** Ready for manual M1 retest  
**Scope:** Selection trigger layout + shared floating positioning (no theme redesign, no ED2-01C)

---

## 1. Actual root cause

Two concrete defects, measured in headless Chrome against `/design-studio/selection`:

### A. Panel class collision with full-viewport overlay root

`Ui::SelectComponent` (also ActionMenu / Popover) applied CSS class **`es-overlay-root`** to the floating panel.

```css
.es-overlay-root { position: fixed; inset: 0; … }
```

`inset: 0` forces the panel to fill the viewport. Measured **before** correction:

| Metric | Before |
|---|---|
| Trigger width | ~323px |
| Panel width | **1448px** (≈ viewport) |
| Panel `className` | `es-select__panel es-overlay-root` |
| Panel `x` | `-8` (viewport bleed / sidebar overlap) |

Same class misuse affected menus/popovers.

### B. Nested interactive controls inside a `<button>` trigger

The select trigger was a `<button>` containing another `<button class="es-select__clear">` (and multi-select tag removes). HTML parsers **auto-close** the outer button, relocating clear/chevron **outside** the trigger.

Measured **before**: `outsideClearCount = 18` (clear controls as siblings of `.es-select__trigger`). Owner-visible effect: clear + chevron appearing underneath the field.

### Not the primary cause (ruled out by measurement)

- Positioning JS itself (once width was not viewport-forced, `bottom-start` + flip worked).
- Transformed ancestors / wrong containing block for fixed coords (after removing `inset: 0`, fixed + `getBoundingClientRect` aligned).
- Tailwind generation missing styles (semantic CSS present; wrong class was the issue).

---

## 2. Trigger layout defects identified

- Nested `<button>` inside `<button>` → broken DOM.
- Clear/chevron not guaranteed inside control bounds.
- Multi-select tags with remove buttons incompatible with button-as-trigger.
- No dedicated flex regions for value area vs trailing actions.

---

## 3. Shared overlay positioning defects identified

- Misuse of `.es-overlay-root` on floating surfaces (select/menu/popover).
- Select open path did not **match panel width to trigger** before measure/place.
- Date/time pickers were previously reparented (fixed earlier in 01B); still audited — content-sized calendars, not viewport-wide.

---

## 4. Corrective architecture

1. **Trigger = `<div role="combobox|button" tabindex="0">`** with:
   - `.es-select__main` (value / tags)
   - `.es-select__actions` (clear `<button>` + chevron)
2. **Panel = `.es-select__panel` only** — never `.es-overlay-root`.
3. **`positionFloating({ matchWidth: true })`** for selects; menus/popovers use `matchWidth: "min"` with max bounds.
4. **`OverlayManager.clear()` on Turbo** retained; panels stay in Stimulus trees.
5. Option checkmarks as trailing `.es-select__option-check` with `margin-inline-start: auto` (RTL-logical).

---

## 5. Component styling improvements

- Compact panel (`max-height: min(18rem, 50vh)`), content-driven height, internal list scroll.
- Search field in `.es-select__search-shell` (full panel width, sticky above list).
- Option padding tightened; selected/hover/disabled states; trailing check.
- Tags wrap inside trigger; clear + chevron remain trailing.

---

## 6. Affected component families

| Family | Change |
|---|---|
| Select / Combobox / MultiSelect | Trigger rebuild; panel class; matchWidth |
| Action menu | Remove overlay-root; min-width positioning |
| Popover | Remove overlay-root; min-width positioning |
| Date/time pickers | Shared `positionFloating` options (content width) |
| Dialog / drawer / sheet | Unchanged intentional modal presentation |

---

## 7. Browser geometry measurements (before → after)

**Standard desktop select (1440×900), sufficient space below:**

| Metric | Before | After |
|---|---|---|
| Trigger w | 323.3 | 323.3 |
| Panel w | **1448** | **323** |
| `widthDelta` | 1124.7 | **0.33** |
| `leadingDelta` | 317 | **0** |
| Gap below trigger | n/a (broken) | **5.8px** |
| Clear inside trigger | false | **true** |
| Chevron inside trigger | false | **true** |
| Outside clear count | 18 | **0** |
| `es-overlay-root` on panel | yes | **no** |

**Nested in drawer:** `widthDelta=0`, `leadingDelta=0`, gap≈5.8px.  
**Near viewport bottom:** flips above (`gap` negative), width still matched.  
**Mobile 390:** width matched (`widthDelta=0`), flipped above when needed.

Evidence JSON: `docs/acceptance/ED2-01B/M1-H1/before/geometry.json`, `…/after/geometry-*.json`.

---

## 8. Nested overlay validation

- Select inside schedule **drawer**: PASS (geometry-nested-drawer.json).
- Dialog/drawer open via triggers (closed-by-default after prior lifecycle fix).
- Console after navigation/open: **severe=0**.

---

## 9. Mobile and responsive validation

Screenshots: 390, 768, 1024, 1440. Mobile geometry file recorded. Near-edge flip verified.

---

## 10. Light and dark theme validation

After shots for light + dark standard/multi. Tokens unchanged (`design_tokens:check` OK).

---

## 11. Automated test results

```
bin/rails test test/integration/select_geometry_browser_test.rb \
  test/components test/lib test/controllers
51 runs, 162 assertions, 0 failures, 0 errors, 0 skips
```

Includes live Studio geometry assertions (Selenium) against `http://127.0.0.1:3001`.

`design_tokens:check` — Design tokens OK (no drift).  
`tailwindcss:build` — ≈ tailwindcss v4.3.5, Done.

Empty `db/schema.rb` (version 0) added so the test DB can `db:prepare` with no domain migrations yet.

Note: ActionDispatch SystemTestCase variant hit Chrome CDP reset noise earlier; geometry coverage uses Selenium integration test + measured JSON artifacts instead.

---

## 12. Browser console results

`docs/acceptance/ED2-01B/M1-H1/browser_console.txt` — **severe=0** after correction.

---

## 13. Screenshot locations

```
docs/acceptance/ED2-01B/M1-H1/
  before/select-open-desktop.png
  before/geometry.json
  after/select-standard-desktop-{light,dark}.png
  after/select-searchable-desktop-light.png
  after/select-multi-desktop-{light,dark}.png
  after/select-grouped-desktop-light.png
  after/select-async-or-dependent-desktop-light.png
  after/select-near-bottom-desktop-light.png
  after/select-inside-drawer-desktop-light.png
  after/select-inside-dialog-desktop-light.png
  after/select-mobile-390-light.png
  after/select-standard-tablet-768-light.png
  after/select-standard-compact-1024-light.png
  after/geometry-*.json
  browser_console.txt
```

---

## 14. Files modified

- `app/components/ui/select_component.rb`
- `app/components/ui/action_menu_component.rb`
- `app/components/ui/popover_component.rb`
- `app/javascript/es/positioning.js`
- `app/javascript/es/picker_common.js`
- `app/javascript/controllers/select_controller.js`
- `app/javascript/controllers/action_menu_controller.js`
- `app/javascript/controllers/popover_controller.js`
- `app/assets/stylesheets/edusentrix-advanced.css` (+ Tailwind rebuild)
- `test/components/ui/select_component_test.rb`
- `test/integration/select_geometry_browser_test.rb`
- `test/application_system_test_case.rb` (scaffold)
- `db/schema.rb` (empty schema for test `db:prepare`)
- Artifacts under `docs/acceptance/ED2-01B/M1-H1/`
- This report

---

## 15. Remaining limitations

- Geometry integration test requires a live Studio on `:3001` (or `EDUSENTRIX_STUDIO_URL`).
- Content-width sizing modes for non-select floaters are min/max bounded, not pixel-perfect design tokens for every menu.
- Near-bottom flip cases use max-height scrolling; visual polish of edge-clipped panels still owner-judged.
- Owner visual “premium feel” judgment still required for M1 retest.
- No ED2-01B-M2 work started.

---

## 16. GO/NO-GO for manual M1 retest

**Recommendation: GO for manual ED2-01B-M1 retest.**

Measured root causes corrected; trigger layout valid; panel width/alignment verified; nested drawer OK; console clean; regression suite green.

**Stop after M1-H1.** Do not proceed to M2 until the owner accepts the corrected selection components.
