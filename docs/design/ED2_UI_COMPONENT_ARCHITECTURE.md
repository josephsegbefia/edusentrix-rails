# ED2 — UI component architecture

**Status:** ED2-01A foundational layer **CLOSED** · ED2-01B advanced interaction layer **implemented — awaiting acceptance**  
**Stack:** ViewComponent + Stimulus + importmap ES modules · Hotwire/Turbo for navigation and framed updates

## Decision

Use **ViewComponent** for reusable Rails UI primitives and **Stimulus** for client behaviour. Shared logic that would otherwise duplicate across controllers lives in **`app/javascript/es/`** (not a separate SPA framework).

### Rationale
- Encapsulated Ruby APIs with templates and unit tests.
- Fits modular monolith without React for design-system controls.
- Same components render inside Design Studio and future product shells.

## Directory structure

```
app/components/application_component.rb
app/components/concerns/ui/picker_field_helpers.rb
app/components/ui/*_component.rb
app/javascript/es/*.js              # shared overlay, date, money, phone, a11y helpers
app/javascript/controllers/*_controller.js
app/assets/stylesheets/edusentrix.css
app/assets/stylesheets/edusentrix-advanced.css
app/views/design_studio/**
lib/civil_date.rb
lib/money_contract.rb
config/importmap.rb                 # pin_all_from app/javascript/es → "es"
```

## Shared modules (`es/`)

| Module | Used by |
|---|---|
| `overlay_manager` | `select`, `dialog`, `drawer`, `sheet`, `popover`, `tooltip`, pickers via `picker_common` |
| `focus_trap` | Modal overlays |
| `positioning` | Anchored panels (select, popover) |
| `picker_common` | All date/time pickers |
| `date_utils` | Pickers, `date-time-picker` zoned ISO |
| `money` | `currency-input` |
| `phone_meta` | `phone-input` |
| `announce` | Selection, tables, pickers, uploader |
| `id` | Overlay instance ids |

## Stimulus controllers

**ED2-01A:** `theme`, `tabs`, `loading-button`, `studio-filter`

**ED2-01B:** `select`, `action-menu`, `date-picker`, `date-range-picker`, `month-picker`, `year-picker`, `time-picker`, `date-time-picker`, `dialog`, `drawer`, `sheet`, `popover`, `tooltip`, `data-table`, `phone-input`, `currency-input`, `otp-input`, `uploader`

Registration: eager load via `stimulus-loading` from `app/javascript/controllers/index.js`.

## Conventions
- Namespace `Ui::`
- Semantic CSS classes prefixed `es-`
- Variants via initializer kwargs (`variant:`, `size:`, `tone:`)
- Form posts: native or hidden named fields remain source of truth; JS syncs display state
- Accessibility: labels, `aria-*`, focus-visible, live regions — owner acceptance ≠ WCAG certification
- No business-domain logic inside components

## Turbo integration
- Data table optional `url` wraps body in `turbo_frame_tag` for partial refresh
- Stimulus `disconnect()` must release overlays, timers, fetches, and blob URLs

## Out of scope (later slices)
- Wizards / command palette (ED2-01C)
- Toast / notification / task centres (ED2-01D)
- Persona shells (ED2-01E)
- Production outbox, Action Cable table sync, real uploads (ED2-02+)

## References
- Advanced APIs: `ED2_ADVANCED_COMPONENT_CONTRACTS.md`
- Completion: `docs/reports/ED2-01B_COMPLETION_REPORT.md`