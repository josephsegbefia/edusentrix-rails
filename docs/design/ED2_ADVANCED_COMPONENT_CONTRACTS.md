# ED2 — Advanced component contracts (ED2-01B)

**Status:** Implemented in `Ui::*` ViewComponents + Stimulus · **not** owner-accepted until manual ED2-01B sign-off  
**Authority:** Extends accepted ED2-01A baseline (Modern Violet light, Violet Midnight dark, `#6D28D9` brand primitive). O-09 final logo remains open.

Shared infrastructure lives under `app/javascript/es/` and is imported via importmap (`pin_all_from "app/javascript/es", under: "es"`). Styles for advanced surfaces: `app/assets/stylesheets/edusentrix-advanced.css`.

**Platform hooks (future, not implemented in 01B):** server-driven table refresh via Turbo frames is demonstrated; production **outbox**, **Action Cable** domain subscriptions, durable upload storage, and SMS/OTP verification are explicitly out of scope until ED2-02+ / ED2-03.

---

## Cross-cutting contracts

### Civil dates vs zoned date-time

| Concept | Submitted shape | Timezone behaviour |
|---|---|---|
| **Civil date** | `YYYY-MM-DD` string | Calendar date only — no shift across zones. Parsed/validated in Ruby via `CivilDate` and in JS via `es/date_utils` (`parseISODate`, `formatISODate`). |
| **Civil month** | `YYYY-MM` | Month granularity; same no-shift rule. |
| **Civil year** | `YYYY` (4 digits) | Year granularity. |
| **Wall time** | `HH:mm` (24h) or 12h display per `hour12` | Local entry; not an instant until combined with date + zone. |
| **Zoned date-time** | Hidden field: UTC ISO-8601 instant | When `DateTimePickerComponent` uses `submit_iso: true` (default if `time_zone` set), hidden `name_iso` receives `zonedDateTimeToUtcIso` from `es/date_utils`. Caller supplies IANA zone (e.g. `America/New_York`); no Ghana/Accra hardcode in components. DST edge cases documented in `test/lib/zoned_datetime_contract_test.rb`. |

### Form integration pattern

- Prefer ordinary HTML form posts: every control exposes `name`/`id` compatible inputs; Stimulus syncs visible UI → hidden/native fields before submit.
- Labels, hints, errors follow ED2-01A `Ui::LabelComponent`, `FieldHintComponent`, `FieldErrorComponent`.
- Invalid server state: pass `error:` to re-render with `aria-invalid` and `is-invalid` field wrapper.

### Overlay stack

`es/overlay_manager` coordinates **modal** (dialog/drawer/sheet: scroll lock + focus trap) and **nonmodal** (select panels, pickers, popovers: outside-click dismiss, reposition). Escape dismisses top eligible entry. Controllers must pop overlays on `disconnect()` for Turbo safety.

### Future platform integration (documented only)

| Area | Hook | 01B state |
|---|---|---|
| Realtime table rows | `data-table` + optional `url` Turbo frame | Frame demo only |
| Async selects | `async_url` on select | Design Studio `demo_options` fixture |
| Uploads | `uploader` simulated progress | No Active Storage / S3 |
| Notifications | — | Not implemented |

---

## Selection family

### `Ui::SelectComponent`

**Stimulus:** `select` · **CSS:** `.es-select`

| Prop | Type | Default | Notes |
|---|---|---|---|
| `name` | String | required | Single: plain name. Multiple: appends `[]` unless name already ends with `[]`. |
| `label`, `hint`, `error` | String | nil | Standard field chrome |
| `options` | Array of Hash | `[]` | Keys: `value`, `label`, `description`, `icon`, `disabled`, `group` |
| `value` | String/Array | nil | Selected value(s) |
| `placeholder` | String | `"Select…"` | |
| `multiple` | Boolean | false | |
| `searchable` | Boolean | false | Sets combobox role on single-select trigger |
| `clearable` | Boolean | true | Disabled when `readonly: true` |
| `disabled`, `required`, `readonly` | Boolean | false | |
| `max_selected` | Integer | nil | Multi only |
| `async_url` | String | nil | Debounced fetch; abort stale requests |
| `dependent_of` | String | nil | CSS selector of parent native select for dependent reload |

**Form submit:** Screen-reader-hidden `<select name=…>` holds authoritative values. Single: one option value. Multi: repeated option values under `name[]`.

**Events:** `change` bubbles from native select when selection changes. No custom DOM events beyond native `change`.

**Stimulus actions (on trigger/panel):** `select#toggle`, `select#clear`, `select#chooseOption`, `select#onTriggerKeydown`, `select#onPanelKeydown`, `select#onSearchInput`, `select#onSearchKeydown`.

**A11y:** Listbox pattern (`role="listbox"`, `role="option"`), `aria-expanded`, `aria-selected`, polite status region, type-ahead on panel. Searchable single uses `role="combobox"` + `aria-autocomplete="list"`.

**Limitations:** Dependent select clears stale options via JS contract; server must re-validate. Async pagination is partial (search fetch, not full infinite scroll). Very large static lists are not virtualized.

### `Ui::ComboboxComponent`

Subclass of `SelectComponent` with `searchable: true`, `multiple: false`. Same contract as select.

### `Ui::MultiSelectComponent`

Subclass with `multiple: true`. Submits `name[]` with multiple string values. Tag UI for selected chips.

### `Ui::ActionMenuComponent`

**Stimulus:** `action-menu` · **CSS:** `.es-action-menu`, `.es-menu`

| Prop | Type | Notes |
|---|---|---|
| `trigger_label` | String | required |
| `items` | Array of Hash | `label`, `icon`, `href` (link item) OR button item; `separator: true`; `disabled`, `data`, `html` |
| `trigger_icon` | String | default `"menu"` |
| `align` | Symbol | `:start` (positioning) |
| `disabled` | Boolean | |

**Form submit:** Not a form field — actions only. Link items navigate; button items fire `action-menu#activate`.

**Events:** `action-menu:select` (bubbles, `detail.item`) on button activation.

**A11y:** `role="menu"` / `menuitem`, keyboard roving focus, Escape closes.

**Limitations:** No submenu support. Not a substitute for `<select>`.

---

## Date and time family

All pickers use `Ui::PickerFieldHelpers` for label/hint/error IDs. **Stimulus** controllers per type. **CSS:** `.es-datepicker`, `.es-timepicker`, `.es-calendar`, `.es-popover`.

### `Ui::DatePickerComponent` — `date-picker`

| Prop | Notes |
|---|---|
| `name`, `value` | Submits `YYYY-MM-DD` on visible text input (or hidden + mirror when `input_type: :hidden`) |
| `min`, `max` | ISO date strings |
| `disabled_dates` | Array of ISO strings |
| `week_starts_on` | 0–6, default `1` (Monday) |
| `locale` | Optional BCP-47 for month/weekday labels |
| `clearable` | default true |

**Events:** `input`, `change` on text input after calendar pick or blur validation.

### `Ui::DateRangePickerComponent` — `date-range-picker`

| Prop | Notes |
|---|---|
| `name_start`, `name_end` | Or `name:` → `name[start]`, `name[end]` |
| `value_start`, `value_end` | ISO dates |
| `max_range_days` | Optional cap |
| `apply_mode` | When true, range commits on Apply |
| Display input | Read-only summary; hidden inputs hold start/end |

**Form submit:** Two fields with ISO civil dates. Does not submit a combined range string.

### `Ui::MonthPickerComponent` — `month-picker`

Submits `YYYY-MM` on named text input.

### `Ui::YearPickerComponent` — `year-picker`

Submits `YYYY` (pattern `\d{4}`).

### `Ui::TimePickerComponent` — `time-picker`

| Prop | Notes |
|---|---|
| `step` | Minute increment, default `5` |
| `hour12` | 12h display vs 24h |
| `min`, `max` | Wall-clock constraints |

Submits canonical `HH:mm` (24h) in the text input name.

### `Ui::DateTimePickerComponent` — `date-time-picker`

| Prop | Notes |
|---|---|
| `name_date`, `name_time` | Default `date`, `time` or `name[date]`, `name[time]` |
| `name_iso` | Hidden instant field, default `occurred_at` or `name[at]` |
| `submit_iso` | When true (or when `time_zone` set), only hidden ISO submits combined instant; date/time inputs omit `name` |
| `time_zone` | IANA string for ISO synthesis |

**A11y:** Separate calendar and time dialogs; Escape closes via picker_common + overlay manager.

**Limitations:** Locale calendars are best-effort (Studio demos). Invalid manual input clears or blocks sync per controller. No native `<input type="date">` as primary UI.

---

## Overlay family

### `Ui::DialogComponent` — `dialog`

| Prop | Default | Notes |
|---|---|---|
| `title`, `description` | nil | `aria-labelledby` / describedby |
| `size` | `:md` | `:sm`, `:md`, `:lg`, `:full` |
| `dismissible` | true | Backdrop / Escape |
| `open` | false | SSR demo when true |
| `footer` | slot | `renders_one :footer` |

**Events:** `dialog:confirm` on confirm button (`dialog#guardConfirm` sets `disabled` + `aria-busy`); `dialog:close@window` external close.

**A11y:** `role="dialog"`, `aria-modal="true"`, focus trap via overlay manager, live announcement on open.

### `Ui::ConfirmDialogComponent`

Wraps `DialogComponent` (`size: :sm`). **Destructive:** cancel button receives `es_autofocus` (not confirm).

### `Ui::DrawerComponent` — `drawer`

Side panel (`side: :left` | `:right`). Same modal stack as dialog; CSS `.es-drawer`.

### `Ui::SheetComponent` — `sheet`

Mobile-oriented bottom sheet; `sheet` controller; modal kind.

### `Ui::PopoverComponent` — `popover`

Requires `trigger` slot. `placement` (default `"bottom"`). Non-modal overlay; `role="dialog"` on panel.

### `Ui::TooltipComponent` — `tooltip`

| Prop | Notes |
|---|---|
| `text` | Tooltip copy (also `aria-describedby` on anchor) |
| `placement` | default `"top"` |

**Contract:** Supplementary only — essential instructions must not rely on tooltip alone (documented in component source).

**Limitations:** Hover/focus driven; touch users need focusable trigger (wrap control in tooltip slot).

---

## `Ui::DataTableComponent` — `data-table`

| Prop | Notes |
|---|---|
| `columns` | `{ key, label, sortable, align: :start|:end|:center, numeric, visible }` |
| `rows` | Array of hashes |
| `row_id_key` | default `:id` |
| `selectable` | When true, checkboxes render |
| `selection_scope` | **`:page`** (default) or `:none` — only `:page` implemented; UI copy states selection is **this page only** |
| `sort_key`, `sort_dir` | Server state |
| `search_query`, `filters`, `pagination` | `{ page, per_page, total }` |
| `url` | When set, enables Turbo frame refresh, sort links, search form |
| `bulk_actions` | Toolbar buttons; `data-table#runBulkAction` (Studio demo stub) |
| `loading`, `error`, `empty_title` | States |

**Form submit:** Row checkboxes use `name="row_ids[]"` with row id values — for demo bulk forms only; **does not** imply dataset-wide selection.

**Stimulus:** `toggleSelectAll`, `toggleRow`, `toggleColumn`, `runBulkAction`, `stopPropagation`.

**Future:** `selection_scope: :dataset` reserved for explicit server contract (select all matching + token) — **not** implemented.

---

## Specialized inputs

### `Ui::PhoneInputComponent` — `phone-input`

| Field | Submits |
|---|---|
| Hidden `name` | Best-effort **E.164** (`+233…`) via `es/phone_meta.toE164` |
| Country `<select>` | Not named — UI only |
| National `<input type=tel>` | Not submitted — UI only |

**Assistive only:** Client metadata is **not** libphonenumber; invalid numbers may yield empty hidden value. **ED2-03** owns verification.

### `Ui::CurrencyInputComponent` — `currency-input`

| Field | Submits |
|---|---|
| Hidden `name` | Canonical **decimal string** (e.g. `"1234.50"`, `"1000"` for JPY) via `es/money.normalizeAmount` |
| Display text input | Not named |

`fraction_digits` defaults from `MoneyContract.fraction_digits(currency)` (Ruby) matching JS rules.

**Limitations:** No negative-amount policy enforced in component (server validates). Float never used for canonical value.

### `Ui::OtpInputComponent` — `otp-input`

| Prop | Notes |
|---|---|
| `length` | 4–8, default 6 |
| Hidden `name` | Single concatenated digit string |

Cells are `inputmode=numeric`, maxlength 1; paste handled by `otp-input#onPaste`. **No** OTP generation or SMS.

---

## `Ui::FileUploaderComponent` — `uploader`

| Prop | Default | Notes |
|---|---|---|
| `name` | `"files"` | `name[]` when `multiple: true` |
| `multiple` | true | |
| `accept` | nil | Passed to file input |
| `max_size_mb` | 10 | Client-side |
| `max_files` | 5 | |

**Form submit:** Standard `<input type="file">` — files post only if form has `multipart` encoding. Studio demos may not actually upload.

**Behaviour:** Drag/drop, keyboard on dropzone, **simulated** progress timers (no network). Preview object URLs revoked on remove/disconnect.

**Future:** Signed direct uploads, virus scan, tenancy authorization — ED2-02 storage phase.

---

## Design Studio fixture endpoints

| Route | Purpose |
|---|---|
| `GET /design_studio/demo_options` | Async combobox/search |
| `GET /design_studio/demo_table` | Turbo-framed table sort/search/page |

Gated by `DesignStudio.enabled?` (same as Studio).

---

## Related docs

- Inventory status: `ED2_COMPONENT_INVENTORY.md`
- Usage snippets: `ED2_COMPONENT_USAGE_GUIDE.md`
- Architecture: `ED2_UI_COMPONENT_ARCHITECTURE.md`
- Completion evidence: `docs/reports/ED2-01B_COMPLETION_REPORT.md`