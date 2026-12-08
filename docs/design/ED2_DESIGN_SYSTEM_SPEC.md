# ED2 — Design system specification (Modern Violet)

**Status:** **Accepted baseline (ED2-01A CLOSED 2026-12-08 via M8)** · D-007/D-008 · Primary `#6D28D9` approved  
**Supporting tokens/fonts/logo:** OPEN O-09 — provisional “E” mark only; do not treat as final logo  
**Canonical source:** `design_tokens/tokens.json` (+ generated CSS/TS)  
**Evidence:** `docs/reports/ED2-01A-M8_FINAL_ACCEPTANCE_REPORT.md`

## Brand feel

Premium, modern, playful, serious, beautiful, exciting, approachable, snappy. Not generic purple-dashboard chrome; not dense ERP.

## Tokens (canonical categories)

Color (brand/accent/neutral/success/warning/danger/info) · light/dark surfaces · typography scale · spacing (4px grid) · radii · elevation · motion durations/easing · focus rings · z-index.

## Modes

Light and dark required; contrast WCAG AA minimum for text/UI. Reduced-motion: replace non-essential animation.

**Accepted themes (do not regress without owner authorization):**
- **Light** — porcelain canvas / Modern Violet actions (`#6D28D9`)
- **Dark (Violet Midnight)** — canvas `#100E18`, sidebar `#15111F`, elevated `#251E33`, dark action `#7C3AED` (M3-H1)

## Interaction standards

Custom dropdowns, searchable/multi selects, date/range/time pickers, phone (E.164), OTP, currency (minor-unit aware), tables, dialogs, drawers, tooltips, popovers, uploaders, skeletons, empty/error states, loading buttons, progress, toasts, notifications, Task Centre, command palette, stepped wizards with draft save/resume, per-step validation, conditional steps, keyboard access.

## Navigation

Only enabled + authorized solutions appear. Role-specific dashboards; avoid daunting mega-nav and long forms.

## Low bandwidth

Prefer progressive disclosure, compressed assets, skeleton-first, offline-tolerant empty states.

## Design Studio

Authoritative interactive reference — requirements in `ED2_DESIGN_STUDIO_ACCEPTANCE_PLAN.md`.  
**ED2-01A foundation implemented and accepted** at `/design-studio` (disabled in production by default). Advanced controls/wizards/shells remain ED2-01B+.
