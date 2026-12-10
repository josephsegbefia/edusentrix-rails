# ED2 — Component usage guide

## Foundational (ED2-01A)

```erb
<%= render Ui::ButtonComponent.new(label: "Save", variant: :primary) %>
<%= render Ui::TextFieldComponent.new(name: "name", label: "Name", required: true) %>
<%= render Ui::AlertComponent.new(title: "Saved", tone: :success) do %>Details<% end %>
<%= render Ui::IconComponent.new(name: "search", size: :md) %>
```

## Reusable cards (Home UI revamp)

Home is the first product page using this card system. Use the components below
when migrating other pages; keep page layout in the page stylesheet. Shared
surfaces, spacing, icons, focus and hover states live in
`app/assets/stylesheets/edusentrix-cards.css` and use the existing design tokens.

| Component | Purpose / inputs |
|---|---|
| `Ui::CardComponent` | General panel: `title`, `description`, `icon`; `actions` and `footer` slots. Existing `padding:` API is preserved. |
| `Ui::HeroCardComponent` | Page introduction: `title`, `eyebrow`, `context`, `description`, optional unchanged `illustration`; `actions` slot. Renders the page h1. |
| `Ui::StatCardComponent` | Label, real `value`, `hint`, `icon`, `accent`, optional `href`. Without a destination it renders a noninteractive article. |
| `Ui::ChecklistCardComponent` | `title`, `description`, `icon`, optional `optional:` badge; `items` with `label`, `description`, `complete`, `href`. Shows actual completion with the shared progress component. |
| `Ui::ActionCardComponent` | Task shortcut: `title`, required `href`, `icon`, optional `description`. |
| `Ui::ResourceCardComponent` | Record/solution preview: `title`, `description`, `icon`, optional `href`; `meta` slot for badges or text. |
| `Ui::DetailsCardComponent` | Read-only summary: `title`, `icon`, `items` containing `label` and `value`. Renders a definition list. |
| `Ui::ActivityCardComponent` | Already scoped feed: `items` containing `title`, `description`, `icon`; configurable title and empty message. |
| `Ui::IconBadgeComponent` | Shared decorative icon tile; `tone: :brand / :info / :success / :warning / :neutral`, `size: :sm / :md`. |
| `Ui::SummaryRowComponent` | Compact body/footer summary: `title`, real `value`, `description`, optional `icon`; `action` slot for a permitted link/button. |

Authorization, tenant scope, destinations, counts, entitlements and readiness stay
in presenters/services/controllers. Components do not query records or activate
solutions. Do not put links or buttons in the `meta` slot of a linked resource
card. Use a panel's `actions`/`footer` slots for independently interactive controls.
An empty checklist has an empty state rather than fabricated completion progress.

```erb
<%= render Ui::CardComponent.new(title: "Quick actions", icon: "layout-grid") do |card| %>
  <% card.with_footer do %>
    <p class="es-card-note">Contextual information for this section.</p>
  <% end %>
  <div class="es-card-actions-grid">
    <%= render Ui::ActionCardComponent.new(
          title: "Register student", href: register_workspace_students_path,
          icon: "graduation-cap"
        ) if @can_register_students %>
  </div>
<% end %>

<%= render Ui::ChecklistCardComponent.new(
      title: "School setup", icon: "school",
      items: @authorized_steps.map { |step|
        { label: step.label, description: step.description,
          complete: step.complete, href: step.path }
      }
    ) %>
```

Use `Ui::BadgeComponent`, `Ui::ButtonComponent`, `Ui::ProgressComponent` and
`Ui::EmptyStateComponent(compact: true)` inside these cards. Progress accepts an
optional `detail:` display string while retaining its accessible `label:`.
Illustrations remain existing assets; the hero component does not transform them.

### Card family identities and controlled variation

Each family keeps its own composition when reused on another page. Presets are
finite presentation choices, not subscription states, trends or readiness rules.

| Family | Identity | Reuse controls |
|---|---|---|
| Overview | Warm editorial sheet, quiet contour pattern, existing illustration in a paper frame | `HeroCardComponent` |
| Statistics | Large numbers, an accent wash and a different small print motif for each preset | Existing `accent:` stays compatible; optional `tone:` / `pattern:` |
| Essential setup | Warm connected steps, completion markers and the next actionable step | `ChecklistCardComponent(appearance: :steps)` |
| Academic readiness | Cool planner grid, real segmented completion and milestone tiles | `ChecklistCardComponent(appearance: :readiness)`; optional per-item `icon:` |
| Quick actions | Soft lavender header, deep violet text and a command grid with lightly varied task accents | `CardComponent(variant: :actions)` + `ActionCardComponent(tone:, pattern:)` |
| Calendar | Compact blue calendar tab and ruled information strip | `DetailsCardComponent(appearance: :calendar)` |
| Collections / solutions | Catalogue panel with coloured cover previews and status metadata | `CardComponent(variant: :collection)` + `ResourceCardComponent(tone:, pattern:)` |
| Activity | Pinned chronological timeline and actual displayed-event count | `ActivityCardComponent` |
| Count summaries | Compact accent strip, clear count and optional authorized action | `SummaryRowComponent(tone:)` |

Named tones: `violet`, `blue`, `cyan`, `amber`, `slate`. Named decorative
patterns: `dots`, `rings`, `grid`, `lines`. They are validated by
`Ui::CardStyleHelpers`. The defaults pair each tone with a repeatable pattern;
callers can select another named pattern without adding page-specific CSS.
Keep status badges semantic (neutral, success, warning, etc.) independently of
these decorative accent colours. Patterns never encode charts or performance.

Home currently uses violet for student snapshots, blue for staff, cyan for
classes and amber for campuses. Finance previews use cyan and timetable previews
use violet. Changing those presets does not alter data, availability or access.

### School profile and record editors

The school profile reuses Home's overview, summary, action and resource families.
Use `Ui::DetailsCardComponent(appearance: :profile, tone: :violet / :blue / :cyan /
:amber / :slate)` for record fields. Its `actions` and `footer` slots accept
independent controls and contextual notes. Items support `full: true` and
`empty: true`; callers supply both the missing-value text and authorization.

`Ui::HeroCardComponent` accepts a `meta` slot for badges and a `visual` slot for
an existing logo or identity mark. A supplied visual takes precedence over the
illustration input. Existing illustration assets remain unchanged.

Use `Ui::TabsComponent(variant: :workspace, id: "school-profile", label: "School
profile sections", tabs: ...)` for record navigation. Each tab accepts `id`,
`label`, optional `icon`, and rendered `content`. The ID namespaces tab/panel
relationships. The shared controller supports Arrow keys, Home/End, one tab stop
and visible keyboard focus. Narrow layouts scroll inside the tab bar.

`Ui::DialogComponent(appearance: :form, icon: "pencil")` opts into the editor
surface. The reusable `.es-form-wizard` styles keep the steps and action footer
visible while `.es-form-wizard__panels` scrolls. Continue and forward jumps
validate fields; the school form's submit handler checks every step and exposes
an invalid field before sending. Server errors reopen the modal on the affected
step. Shared text, select, phone and textarea controls keep their existing APIs.
The native logo file input retains its actual multipart value; the Studio's
simulated uploader is not used for persisted records.

`Ui::EmptyStateComponent(illustration: ...)` can display an existing illustration
for a record collection with no entries. Compact Home empty states are unchanged.

## Selection (ED2-01B)

```erb
<%= render Ui::SelectComponent.new(
      name: "term_id",
      label: "Term",
      options: [{ value: "t1", label: "Term 1" }, { value: "t2", label: "Term 2" }],
      value: "t1"
    ) %>

<%= render Ui::ComboboxComponent.new(name: "student_id", label: "Student", async_url: design_studio_demo_options_path) %>

<%= render Ui::MultiSelectComponent.new(
      name: "class_ids",
      label: "Classes",
      options: [{ value: "c1", label: "Form 1A" }],
      value: ["c1"]
    ) %>

<%= render Ui::ActionMenuComponent.new(
      trigger_label: "Actions",
      items: [{ label: "Edit", icon: "settings" }, { separator: true }, { label: "Archive", icon: "x" }]
    ) %>
```

## Date and time (ED2-01B)

```erb
<%= render Ui::DatePickerComponent.new(name: "starts_on", label: "Start date", value: "2026-09-01") %>

<%= render Ui::DateRangePickerComponent.new(
      name: "report_period",
      label: "Report period",
      value_start: "2026-01-01",
      value_end: "2026-03-31"
    ) %>

<%= render Ui::DateTimePickerComponent.new(
      name: "scheduled",
      label: "Scheduled at",
      time_zone: "Africa/Accra",
      value_date: "2026-06-15",
      value_time: "09:00"
    ) %>
```

Submitted shapes: civil `YYYY-MM-DD`, range as two fields, zoned bundle as hidden UTC ISO when `time_zone` / `submit_iso` — see `ED2_ADVANCED_COMPONENT_CONTRACTS.md`.

## Overlays (ED2-01B)

```erb
<%= render Ui::DialogComponent.new(title: "Invite guardian", open: false) do |d| %>
  <% d.with_footer do %>
    <%= render Ui::ButtonComponent.new(label: "Cancel", variant: :secondary, data: { action: "click->dialog#close" }) %>
    <%= render Ui::ButtonComponent.new(label: "Send", variant: :primary) %>
  <% end %>
  <p>Simulated form body.</p>
<% end %>

<%= render Ui::ConfirmDialogComponent.new(
      title: "Delete record?",
      message: "This cannot be undone in a real workflow.",
      destructive: true
    ) %>

<%= render Ui::TooltipComponent.new(text: "Optional detail only") do %>
  <%= render Ui::IconButtonComponent.new(icon: "info", label: "More info") %>
<% end %>
```

## Data table (ED2-01B)

```erb
<%= render Ui::DataTableComponent.new(
      columns: [{ key: :name, label: "Name", sortable: true }, { key: :score, label: "Score", numeric: true, align: :end }],
      rows: [{ id: 1, name: "Ada", score: 98 }],
      selectable: true,
      selection_scope: :page,
      url: design_studio_demo_table_path,
      pagination: { page: 1, per_page: 10, total: 42 }
    ) %>
```

## Specialized inputs (ED2-01B)

```erb
<%= render Ui::PhoneInputComponent.new(name: "phone", label: "Mobile", country: "GH") %>
<%= render Ui::CurrencyInputComponent.new(name: "amount", label: "Fee", currency: "GHS", value: "120.00") %>
<%= render Ui::OtpInputComponent.new(name: "otp", label: "Verification code", length: 6) %>
```

## File uploader (ED2-01B)

```erb
<%= form_with url: "#", multipart: true do %>
  <%= render Ui::FileUploaderComponent.new(name: "documents", accept: "image/*,application/pdf", max_files: 3) %>
<% end %>
```

Upload progress in Studio is **simulated** — not production storage.

---

See Design Studio sections for live states. Inventory: `ED2_COMPONENT_INVENTORY.md`. Full APIs: `ED2_ADVANCED_COMPONENT_CONTRACTS.md`.
