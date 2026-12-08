# ED2 — Design token reference

## Source of truth
`design_tokens/tokens.json`

## Generate
```bash
bin/rails design_tokens:generate
```

## Drift check
```bash
bin/rails design_tokens:check
```

## Generated outputs
- `app/assets/stylesheets/design_tokens.generated.css` — CSS custom properties (`--es-*`), light `:root` + `html.dark`
- `app/javascript/design_tokens.generated.ts` — provisional shared/mobile export (O-08 repos not inspected)
- `design_tokens/generated.manifest.json` — digest for drift detection

## Layers
1. **Primitive** — raw palette, type, space, radius, motion, z-index
2. **Semantic** — light/dark fg/bg/border/focus/status
3. **Component** — button/input/card radii, control height

## Approved brand anchors
Primary `#6D28D9` · Bright `#8B5CF6` · Deep `#4C1D95` · Soft Lavender `#EDE9FE` · Ocean Cyan · Warm Gold · neutrals · functional success/warning/danger/info

Where contrast fails for body text on dark surfaces, semantic brand foreground uses lavender `#C4B5FD` without changing the primary brand hex.
