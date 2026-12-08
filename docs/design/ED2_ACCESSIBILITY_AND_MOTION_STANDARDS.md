# ED2 — Accessibility and motion standards (01A baseline)

- WCAG AA contrast targets for text/UI; adjust semantic usage before changing brand primary.
- Visible `:focus-visible` rings using `--es-color-focus-ring`.
- Controls expose accessible names (labels, `aria-label` on icon buttons).
- Tabs use `role=tablist/tab/tabpanel` with `aria-selected`.
- Progress bars expose `role=progressbar` valuemin/max/now.
- Reduced motion: token durations → 0; skeleton shimmer disabled; spinner animation suppressed.
- Theme: system/light/dark with localStorage persistence + boot script to reduce flash.
- RTL readiness: logical properties for switch thumb; avoid hard-coded left/right in new CSS where practical.
- Touch targets: control heights sm/md/lg (2rem / 2.5rem / 3rem).
- Long labels: wrap in headers/buttons; avoid truncation without title.
