# ED2-01A-M3-H1 Completion Report — Premium Dark Mode Refinement

**Checkpoint:** ED2-01A-M3-H1  
**Date:** 2026-12-08  
**Scope:** Dark semantic token refinement + minimal hierarchy CSS wiring only. Light mode, brand primitive `#6D28D9`, theme engine, and component architecture preserved.  
**Studio URL (local):** `http://127.0.0.1:3001/design-studio`  
**Out of scope:** ED2-01A-M4, ED2-01B, business domains, theme-engine rebuild, commit/push.

---

## 1. Actual visual issues identified

Captured from live Design Studio dark mode **before** token changes (`docs/acceptance/ED2-01A/M3-H1/before/`):

1. **Flat hierarchy** — Sidebar and main surfaces shared `--es-color-bg-surface` (`#1C1828`); canvas (`#13111C`) was only marginally darker, so sidebar/cards read as one plane.
2. **Near-black canvas** — Canvas resolved to `primitive.color.ink.950` (`#13111C`), feeling muddy rather than violet-midnight.
3. **Neon status colors** — Success/warning/danger foregrounds (`#4ADE80`, `#FBBF24`, `#F87171`) read harsh on thin soft backgrounds.
4. **Harsh / low-AA borders** — Dark borders (`#3A334C` / `#524A68`) felt sharp against similar surfaces and later measured below 3:1 UI contrast before AA tuning.
5. **Heavy black elevation** — Shadows reused light-mode black elevation, not violet-tinted dark elevation.
6. **No dedicated hierarchy tokens in CSS** — `.es-studio-sidebar` used surface; cards lacked `elevated` / `hover` semantic wiring.

No theme-engine functional defect was observed (switcher, persistence, and Turbo nav worked before and after).

---

## 2. Previous and refined dark palettes

| Role | Previous (pre-M3-H1) | Refined (M3-H1) |
|------|----------------------|-----------------|
| Canvas | `#13111C` | `#100E18` |
| Sidebar | (same as surface) `#1C1828` | `#15111F` |
| Surface | `#1C1828` | `#1C1728` |
| Elevated | (absent / surface) | `#251E33` |
| Hover | (ad hoc) | `#2E2540` |
| Border default / strong | `#3A334C` / `#524A68` | `#726884` / `#8A809C` *(AA-tuned from proposed `#342B43` / `#40344F`)* |
| Foreground default / muted / subtle | prior dark fg set | `#F5F3FF` / `#B5ADC6` / `#A49CB8` |
| Primary action (dark) | brand `#6D28D9` | `#7C3AED` |
| Brand accent text / soft | prior | `#B69AFB` / `#DDD6FE` on soft `#30243F` |
| Status fg (success/warn/danger) | `#4ADE80` / `#FBBF24` / `#F87171` | `#86EFAC` / `#FCD78A` / `#FDA4AF` (+ info `#93C5FD`) |
| Elevation | heavy black reuse | violet-tinted `shadow-elevation-1/2`, `shadow-focus` |

**Unchanged:** `primitive.color.violet.600` = `#6D28D9`; entire `semantic.light` block.

---

## 3. Semantic token changes

**File:** `design_tokens/tokens.json` → regenerated CSS/TS/manifest.

**Dark-only expansions / updates:**
- Hierarchy: `color-bg-sidebar`, `color-bg-elevated`, `color-bg-hover`
- Status borders: `color-border-success|warning|danger|info`
- Refined canvas/surface/fg/brand-action/status soft+fg sets
- Dark elevation shadows (violet-tinted, low opacity)

**Light:** matching hierarchy/status-border keys added as light fallbacks so generated CSS is complete; **no light palette redesign**.

**Generate/check:** `bin/rails design_tokens:generate` and `design_tokens:check` (no drift). Tailwind rebuild picked up vars in `app/assets/builds/tailwind.css`.

---

## 4. Component appearance improvements

Observed after regeneration + CSS wiring (after shots):

- Primary actions in dark use brighter `#7C3AED` with white label (~5.7:1).
- Secondary / ghost buttons use elevated + hover surfaces and calmer borders (no hardcoded hex scatter).
- Inputs keep surface base; focus uses brand border + elevated fill.
- Alerts use soft status backgrounds + dedicated status border tokens (less neon).
- Stat/cards read lifted via `bg-elevated` + soft violet elevation shadow.
- Nav active/hover uses brand-soft + hover surface tokens.

---

## 5. Surface hierarchy improvements

| Layer | Token | Dark value | CSS consumers (examples) |
|-------|-------|------------|--------------------------|
| Canvas | `--es-color-bg-canvas` | `#100E18` | body / studio shell |
| Sidebar | `--es-color-bg-sidebar` | `#15111F` | `.es-studio-sidebar` |
| Surface | `--es-color-bg-surface` | `#1C1728` | inputs / standard panels |
| Elevated | `--es-color-bg-elevated` | `#251E33` | `.es-stat`, secondary buttons, focused inputs |
| Hover | `--es-color-bg-hover` | `#2E2540` | nav hover, secondary hover |

Sidebar is now visibly distinct from canvas and elevated cards; hierarchy is no longer a single shared surface.

---

## 6. Accessibility contrast results

WCAG 2.2 AA targets: **4.5:1** normal text, **3:1** large text / non-text UI.

| Pair | Colors | Ratio | Result |
|------|--------|------:|--------|
| FG on canvas | `#F5F3FF` / `#100E18` | 17.44:1 | PASS text |
| Muted FG on canvas | `#B5ADC6` / `#100E18` | 8.89:1 | PASS text |
| Subtle FG on canvas | `#A49CB8` / `#100E18` | 7.31:1 | PASS text |
| FG on surface | `#F5F3FF` / `#1C1728` | 15.92:1 | PASS text |
| FG on elevated | `#F5F3FF` / `#251E33` | 14.59:1 | PASS text |
| Brand accent on soft | `#B69AFB` / `#30243F` | 6.21:1 | PASS text |
| White on primary action | `#FFFFFF` / `#7C3AED` | 5.70:1 | PASS text |
| Border default vs surface | `#726884` / `#1C1728` | 3.35:1 | PASS UI (≥3:1) |
| Border strong vs surface | `#8A809C` / `#1C1728` | 4.70:1 | PASS |
| Border default vs elevated | `#726884` / `#251E33` | 3.07:1 | PASS UI |
| Success FG on soft | `#86EFAC` / `#142B22` | 10.70:1 | PASS text |
| Warning FG on soft | `#FCD78A` / `#302516` | 10.86:1 | PASS text |
| Danger FG on soft | `#FDA4AF` / `#331D29` | 8.24:1 | PASS text |
| Info FG on soft | `#93C5FD` / `#19283E` | 8.23:1 | PASS text |
| Status borders vs soft | various | ≥3.47:1 | PASS UI |
| Focus ring vs canvas | `#A78BFA` / `#100E18` | 7.03:1 | PASS |

**Note:** Proposed dark borders `#342B43` / `#40344F` failed ~1.3:1 vs surfaces; replaced with `#726884` / `#8A809C` to meet UI AA while keeping violet-midnight character.

---

## 7. Light-mode preservation evidence

- Primitive brand remains `#6D28D9`.
- Light semantic canvas still resolves to porcelain (`#F8F7FC` in generated CSS).
- Light screenshots after dark work:
  - `docs/acceptance/ED2-01A/M3-H1/light-preserved/overview-desktop-light-before.png`
  - `docs/acceptance/ED2-01A/M3-H1/light-preserved/overview-desktop-light-after.png`
  - `docs/acceptance/ED2-01A/M3-H1/light-preserved/components-desktop-light-after.png`
- Visual: light Overview still shows white/porcelain surfaces, `#6D28D9` primary actions, and accepted Modern Violet chrome — no light redesign.

Automated guard: `test/lib/dark_mode_tokens_test.rb` asserts light canvas mapping and `#6D28D9` primitive unchanged.

---

## 8. Theme-engine regression results

Manual / browser checks on Design Studio (`theme` controller + `theme_boot.js` unchanged):

| Check | Result |
|-------|--------|
| Theme switcher Light / Dark / System | OK |
| Dark persists after refresh (`localStorage` + `.dark`) | OK (`persisted dark after refresh=true`) |
| Turbo section nav (Overview → Foundations → …) | OK |
| Reduced-motion tokens still present | OK (unchanged motion token path) |
| Severe browser console errors | **0** (`docs/acceptance/ED2-01A/M3-H1/browser_console.txt`) |
| Theme engine rebuilt? | **No** — intentional |

Controller coverage: `test/controllers/theme_persistence_test.rb`.

---

## 9. Responsive validation

Dark after screenshots:

| Viewport | Artifact |
|----------|----------|
| 1440 desktop | `after/*-desktop-dark.png` (Overview, Foundations, Typography, Components, Playground, semantic/buttons) |
| 1024 compact | `after/overview-compact-1024-dark.png` |
| 768 tablet | `after/overview-tablet-768-dark.png` |
| 390 mobile | `after/overview-mobile-390-dark.png` |

Sidebar + content remain usable; hierarchy tokens apply at all widths. No mobile-repo changes.

---

## 10. Automated test results

```
bin/rails test test/lib test/controllers/theme_persistence_test.rb \
  test/controllers/design_studio_controller_test.rb test/components

20 runs, 51 assertions, 0 failures, 0 errors, 0 skips
```

Focused additions:
- `test/lib/dark_mode_tokens_test.rb` — dark canvas/sidebar/elevated/hover, `#7C3AED` dark action, light `#6D28D9` + porcelain preserved, generator drift check.
- Existing generator / Design Studio / component / theme persistence tests remain green.

---

## 11. Before-and-after screenshot locations

**Before (dark):** `docs/acceptance/ED2-01A/M3-H1/before/`
- overview / foundations / typography / components / playground / semantic-and-buttons / overview-mobile-390

**After (dark):** `docs/acceptance/ED2-01A/M3-H1/after/`
- same sections + tablet/compact overview + buttons-and-inputs

**Light preserved:** `docs/acceptance/ED2-01A/M3-H1/light-preserved/`

**Console:** `docs/acceptance/ED2-01A/M3-H1/browser_console.txt`

Computed body background after refine: `rgb(16, 14, 24)` = `#100E18`.

---

## 12. Files modified

| Path | Change |
|------|--------|
| `design_tokens/tokens.json` | Dark semantic overhaul + light fallback keys for new hierarchy/status borders |
| `app/assets/stylesheets/design_tokens.generated.css` | Regenerated |
| `app/javascript/design_tokens.generated.ts` | Regenerated |
| `design_tokens/generated.manifest.json` | Regenerated |
| `app/assets/stylesheets/edusentrix.css` | Sidebar/elevated/hover/alert/nav/button/input wiring to new vars |
| `app/assets/builds/tailwind.css` | Rebuild consuming tokens |
| `test/lib/dark_mode_tokens_test.rb` | New focused assertions |
| `test/controllers/theme_persistence_test.rb` | Theme persistence coverage |
| `docs/acceptance/ED2-01A/M3-H1/**` | Before/after/light-preserved artifacts |
| `docs/reports/ED2-01A-M3-H1_COMPLETION_REPORT.md` | This report |

---

## 13. Remaining issues or limitations

1. **Owner visual judgment required** — AA contrast PASS does not automatically equal “as pleasing as light”; M3 retest is subjective + functional.
2. **Border AA tradeoff** — Borders were lightened vs the original proposal to hit ≥3:1; owner may prefer softer borders with reduced UI contrast if aesthetics win (would need explicit exception).
3. **Info alert still cool-blue** — Harmonized soft/border tokens, but info remains blue-family by semantic role (not brand-violet).
4. **No commit/push** — Changes are local until owner authorizes.
5. **ED2-01A-M3 theme-engine acceptance** remains gated on owner retest of this dark refinement; M4 / 01B not started.

---

## 14. GO/NO-GO recommendation for manual ED2-01A-M3 retest

**Recommendation: GO for manual ED2-01A-M3 retest.**

Evidence for GO:
- Measured before issues addressed via dark tokens + hierarchy CSS only
- Light mode and `#6D28D9` preserved (screenshots + tests)
- WCAG 2.2 AA pairs for key text/UI combinations PASS (borders AA-tuned)
- Theme engine not rebuilt; persistence/switcher regression OK
- 20 automated tests / 51 assertions green
- Before/after artifacts and this report ready for owner review

**Stop condition:** Await owner acceptance of refined dark theme before ED2-01A-M4 or ED2-01B.
