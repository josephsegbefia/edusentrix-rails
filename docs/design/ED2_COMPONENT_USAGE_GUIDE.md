# ED2 — Component usage guide

## Context-aware workspaces (ED2-NAV-01)

Use the shared workspace shell and switcher — do not invent a second application chrome for commercial solutions.

- Architecture: `docs/architecture/ED2_CONTEXT_AWARE_WORKSPACES.md`
- Registry: `Navigation::WorkspaceCatalogue`, `Navigation::WorkspaceAvailability`, `Navigation::Registry`
- Design Studio: `/design-studio/workspaces`
- CSS: `.es-app-workspace*` in `edusentrix-workspace.css`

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

## Directory records and pagination

Students, Guardians and Staff share the `es-directory-page` shell, `es-person-card-grid`, toolbar, table and responsive pagination styles. Reuse these classes when adding another directory.

Use `Ui::PersonCardComponent` for a student, staff member or contact. Supply only supported details; the entire card is one link, so avoid nested links or buttons. Status and the optional badge remain concise metadata.

```erb
<%= render Ui::PersonCardComponent.new(
      name: student.display_name, href: workspace_student_path(student),
      subtitle: class_name, identifier: student.student_identifier,
      status: student.status,
      details: [{ icon: "building-2", label: "Campus", value: campus_name }]
    ) %>

<%= render Ui::PaginationComponent.new(
      page: directory.page, per_page: People::StudentDirectory::PER_PAGE,
      total_count: directory.total_count, item_label: "students",
      label: "Student directory pages",
      url: ->(page) { workspace_students_path(directory.query_params(page: page)) }
    ) %>
```

Pagination performs no database queries. The caller supplies the filtered count and a URL builder that preserves its search, segments, filters and view. It renders an accurate result range, disabled boundaries, a bounded window of page links and direct endpoints. Phone layouts retain Previous/Next and a compact position. Clamp stale requested pages before fetching rows, memoize the filtered count and include a unique ordering tie-breaker. Rendering a single-page footer is useful; zero-result directories can use the existing empty-state component.

Student and staff CSV imports share `workspace/shared/csv_import_dialog`, `workspace/shared/csv_import_preview` and `CsvImportController`. Supply the route, unique frame/file IDs, item label, column guidance and supported workflow notes. The file stays in the form during preview; selecting another file resets confirmation. Keep assignments, invitations and login access separate from imported identity records. The student controller retains its existing identifiers through a compatibility subclass.

Mount form dialogs in the workspace layout’s `content_for :modals` slot and use `dialog-open` triggers from hero/cards. This keeps overlays outside card stacking contexts. Use `appearance: :form`, an icon, and the shared `es-form-wizard` steps/panels/actions structure to match the school editor. A populated frame rendered after a server error must allow immediate step navigation; keep initial registration lazy so opening a directory does not create a draft.

Team memberships use `Ui::PersonCardComponent` with the `es-person-card--team` accent and explicit role/scope metadata. Invitation history and the team preview reuse `workspace/invitations/invitation_card`; mask recipients, derive overdue pending records as expired, and expose reminder/revoke actions only for current pending invitations. The shared invitation form works in the form dialog and standalone page. It retains full-response submission, with `form-submission` providing busy feedback, duplicate-submit protection and browser-back recovery.

Solution previews reuse `Ui::ResourceCardComponent` through `workspace/solutions/solution_card`, with product-specific tones and an availability badge separate from entitlement and saved-interest state. Keep interest changes separate from subscriptions. Use customer-facing release-group labels in filters; preserve their existing query values.

Notifications use `workspace/notifications/notification` as a compact inbox row, grouped by date, with an explicit read state and a separate mark-read action. Keep recipient and organisation scopes identical across the directory, read actions and header counts. Preserve filters and clamp the page again after read actions remove rows from an unread segment.

Use `Ui::TaskCardComponent` for operational work, supplying a destination, state, queued timestamp and optional measured progress/stage. Supply percentages only for measurable tasks; stage-only work must not invent a percentage. The account menu lives in `workspace/shared/account_menu` and reuses `action-menu` keyboard, dismissal and positioning behaviour. Its links follow the user's actual permissions, and sign-out remains a DELETE form. Optional menu width values retain the existing defaults for other menus.

Campus profiles compose `Ui::HeroCardComponent` with blue location and cyan contact `Ui::DetailsCardComponent` records using `appearance: :profile`. The same campus form serves the profile's form-style dialog and standalone create/edit routes. Keep persisted profile values separate from an invalid edit draft, retain the parent-school relationship, and preserve legacy contact numbers that cannot be normalized. Escape closes a nested country selector before it closes the edit dialog.

Campus directory cards reuse `workspace/campuses/campus_card` and `Ui::AcademicCardComponent`, with a map icon and lifecycle-specific tone. The directory shares hero, metrics, filters, table and pagination patterns with other directories. Its create dialog reuses the campus form; retain the selected school and entered fields after validation. Resolve filter labels from the authorized relation, clamp stale pages and keep stable ordering when names match.

Staff profiles reuse that hero and detail-card family, `Ui::AcademicCardComponent` for teaching assignments, and the existing staff wizard for editing. Mount edit, assignment and invitation forms in `content_for :modals` with `appearance: :form`. Keep invalid drafts separate from saved profile values and preserve entered assignment choices after validation. Apply the canonical resource scope to assignment reads, expose teaching actions only for eligible staff, and distinguish a linked account from an active workspace membership. A pending invitation links to invitation management instead of inviting again.

## Academic setup

Academic setup pages use `workspace/shared/academic_header` for their hero, actions and four-page navigation. `Ui::AcademicCardComponent` supplies an icon, status, optional title link, factual rows and an optional actions slot. Use blue calendars, stage-coloured education levels, cyan classes and category-coloured subjects; retain the shared spacing and patterns. Classes and subjects use the same `Ui::PaginationComponent` contract as the people directories.

Year and bulk-class flows use `workspace/shared/wizard_steps` with `appearance: :form`, the `es-academic-frame` wrapper, and `es-academic-form` with scrolling panels and fixed actions. Keep previews separate from confirmation, give repeated inputs unique IDs, and reopen the populated dialog after validation errors. Stage-wide education-level selection changes local checkboxes; only Confirm activates records.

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
