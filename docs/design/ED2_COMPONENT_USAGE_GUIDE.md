# ED2 — Component usage guide

## Foundational (ED2-01A)

```erb
<%= render Ui::ButtonComponent.new(label: "Save", variant: :primary) %>
<%= render Ui::TextFieldComponent.new(name: "name", label: "Name", required: true) %>
<%= render Ui::AlertComponent.new(title: "Saved", tone: :success) do %>Details<% end %>
<%= render Ui::IconComponent.new(name: "search", size: :md) %>
```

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