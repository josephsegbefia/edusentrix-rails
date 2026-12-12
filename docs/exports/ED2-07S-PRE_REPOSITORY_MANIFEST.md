# ED2-07S-PRE — Repository and Design-System Review Manifest

**Purpose:** External review package before a new unified School Day + Timetable scheduling foundation.  
**Repository:** `/Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-rails`  
**Working tree:** Latest, including uncommitted owner-approved improvements (read-only export).  
**Git HEAD (at export):** `f0ce5b1` on `master` (working tree also contains local modifications and untracked files included in the archive).  
**Export timestamp:** `20261211T172017Z`  
**Archive:** `docs/exports/ED2-07S-PRE_edusentrix-rails_20261211T172017Z.zip`  
**Archive absolute path:** `/Users/josephelormsegbefia/Desktop/elorm/appsentrix/edusentrix-rails/docs/exports/ED2-07S-PRE_edusentrix-rails_20261211T172017Z.zip`  
**Archive size / entries:** ~104 MiB compressed · **2037** entries · security exclusion scan **0** hits  
**Constraint:** No application code was modified for this export. No commit / push / deploy / migration / DB changes.
---

## A. Current implementation status

### Checkpoint

| Item | Status |
|------|--------|
| ED2-07P Persona workspace | Implemented — owner review |
| ED2-07A Timetable foundation | Implemented |
| ED2-07B Timetable configuration | Implemented — owner review |
| ED2-07B+ Intelligent School Day Designer | **REMOVED** (ED2-07B+ RESET) |
| ED2-07B+ RESET | **CLOSED (local)** — see `docs/reports/ED2-07B-PLUS-RESET_CLOSURE_REPORT.md` |
| ED2-07C Generation engine | Not started — blocked pending new School Day foundation |
| ED2-07D Review/publish | Not started |
| This task (ED2-07S-PRE) | Repository + design-system export only |

### School Day removal status

- **Active application code:** none (`SchoolDay::` / `app/**/*school_day*` absent).
- **Routes / nav / permissions:** no School Day entry points.
- **Schema:** drop migration `db/migrate/20261211140000_ed2_07bp_reset_drop_school_day.rb`; prior create migrations retained historically then dropped; owner OrbStack DB verified empty of `school_day_*` in RESET closure report.
- **Residual (intentional):** Timetable readiness check key `"school_day"` reporting missing foundation; removal regression test `test/integration/workspace/school_day_removal_test.rb`; historical docs/reports under `docs/reports/ED2-07B-PLUS*` and acceptance folders (superseded — do not treat as active requirements).
- **Historical migrations still in tree:** `20261211040000_ed2_07b_plus_school_day_structures.rb`, `20261211083000_ed2_07bp_operating_windows.rb`, plus the drop migration (for audit trail).

### Surviving Timetable foundation

| Layer | Paths |
|-------|--------|
| Models | `app/models/timetable/{calendar,time_slot,lesson_requirement,teacher_availability,room,constraint_rule,allocation,conflict,generation_request,version}.rb` |
| Services | `app/services/timetable/{access,readiness,configuration_readiness,configuration_validator,generation_input_builder,conflict_detector,publisher,constraints/registry}.rb` |
| Controllers | `app/controllers/workspace/timetable/**` |
| Views | `app/views/workspace/timetable/**` |
| Routes | `config/routes.rb` → `namespace :timetable` under workspace |
| Tests | `test/services/timetable/**`, related integration tests |

### Relevant scheduling models (summary)

- **Calendar** — school + academic year scoped timetable calendar; teaching days; configuration hub.
- **TimeSlot** — period/slot definitions on a calendar (current period representation after School Day removal).
- **LessonRequirement** — subject/class demand (including bulk flows).
- **TeacherAvailability** — teacher availability windows.
- **Room** — facilities.
- **ConstraintRule** — hard/soft constraint configuration.
- **Allocation / Conflict** — placement and conflict records (foundation; solver not live).
- **GenerationRequest / Version** — generation requests and immutable version/snapshot storage.

### Relevant scheduling services

- `Timetable::Access` — entitlement/authorization boundary for Timetable surfaces.
- `Timetable::ConfigurationReadiness` — actionable readiness checklist; `school_day_foundation` required check currently **missing**; `ready_for_generation_request?` always **false**.
- `Timetable::ConfigurationValidator` — configuration validity issues.
- `Timetable::GenerationInputBuilder` — immutable snapshot builder; **SCHEMA_VERSION `ed2-07b.3`**; School Day structures payload **omitted** after RESET; historical snapshots with old keys remain opaque-readable.
- `Timetable::ConflictDetector`, `Publisher`, `Constraints::Registry`.

### Timetable readiness requirements (current)

Required checks include academic year, classes, offerings, periods/time slots, **school day foundation (missing)**, teaching days, lesson requirements, teaching assignments, teacher availability, facilities, constraints, and related student/context checks as implemented in `ConfigurationReadiness`. Generation remains unavailable until a new School Day foundation exists and 07C is approved.

### Generation-input architecture

- Builder: `app/services/timetable/generation_input_builder.rb`
- Persists validated snapshots onto `Timetable::Version` when `ready_for_snapshot?`
- Minimizes PII (no student names/guardians/finance/credentials in payload)
- Compatible schema labels listed in `COMPATIBLE_WITH` (includes retired `ed2-07bp.*` for read compatibility only)

### Remaining known blockers

1. **No School Day / operating-day structure domain** after RESET — unified replacement not started.
2. **ED2-07C/D blocked** until new foundation + owner-approved scheduling architecture.
3. Timetable commercially not purchasable; solver not started.
4. Toast / formal wizard shell components still marked later in design inventory (workarounds exist via pages + Stimulus).
5. ViewComponent dependency advisory remains a release gate (tracked historically).

---

## B. Design-system inventory

**Canonical theme:** Modern Violet (accepted ED2-01A). Primary brand `#6D28D9`. Typography: **Outfit** (display) + **Source Sans 3** (body). Light mode product surfaces. Spec: `docs/design/ED2_DESIGN_SYSTEM_SPEC.md`.

### Tokens and foundations

| Concern | Path |
|---------|------|
| Canonical tokens | `design_tokens/tokens.json` |
| Generator | `lib/design_tokens/generator.rb`, `lib/tasks/design_tokens.rake` |
| Generated CSS | `app/assets/stylesheets/design_tokens.generated.css` |
| Generated TS | `app/javascript/design_tokens.generated.ts` |
| Manifest | `design_tokens/generated.manifest.json` |
| Token reference doc | `docs/design/ED2_DESIGN_TOKEN_REFERENCE.md` |
| Fonts | `app/assets/stylesheets/fonts.css`, `app/assets/stylesheets/outfit/`, `source-sans-3/` |
| Core CSS | `app/assets/stylesheets/edusentrix.css`, `edusentrix-workspace.css`, `edusentrix-cards.css`, `edusentrix-advanced.css`, `edusentrix-directories.css`, `edusentrix-profiles.css`, `edusentrix-auth.css`, marketing CSS |
| Built Tailwind CSS | `app/assets/builds/tailwind.css` |

### Design Studio

| Item | Path / route |
|------|----------------|
| Entry | `/design-studio` (`DesignStudio.enabled?`) |
| Controller | `app/controllers/design_studio_controller.rb` |
| Layout | `app/views/layouts/design_studio.html.erb` |
| Sections | `app/views/design_studio/sections/_*.html.erb` (overview, foundations, typography, components, selection, datetime, tables, overlays, compositions, icons, uploaders, specialized, playground, coming_soon) |
| Demo APIs | `app/controllers/design_studio/demo_*` |
| Guides | `docs/design/ED2_DESIGN_STUDIO_GUIDE.md`, `ED2_DESIGN_STUDIO_ACCEPTANCE_PLAN.md` |

### ViewComponents (`app/components/ui/`)

| Category | Components (reusable) | Notes / examples |
|----------|----------------------|------------------|
| Shell / headers | `PageHeaderComponent`, `SectionHeaderComponent`, `BreadcrumbsComponent`, `BackLinkComponent`, `ContainerComponent` | Workspace pages; academic headers |
| Buttons / links | `ButtonComponent`, `IconButtonComponent`, `LinkComponent` | Everywhere; Design Studio components section |
| Cards | `CardComponent`, `HeroCardComponent`, `StatCardComponent`, `ActionCardComponent`, `ResourceCardComponent`, `DetailsCardComponent`, `ActivityCardComponent`, `ChecklistCardComponent`, `PersonCardComponent`, `AcademicCardComponent`, `TaskCardComponent`, `SummaryRowComponent`, `IconBadgeComponent` | Home (`workspace/show`), solutions, directories — styles in `edusentrix-cards.css` |
| Selection | `SelectionCardComponent`, `SelectionGroupComponent`, `SelectComponent`, `MultiSelectComponent`, `ComboboxComponent`, `CheckboxComponent`, `RadioComponent`, `SwitchComponent` | Invitations, subjects offerings, education levels, Design Studio `_selection` |
| Inputs | `TextFieldComponent`, `TextareaComponent`, `SearchFieldComponent`, `LabelComponent`, `FieldHintComponent`, `FieldErrorComponent`, `PhoneInputComponent`, `CurrencyInputComponent`, `OtpInputComponent` | Forms across workspace |
| Date/time | `DatePickerComponent`, `DateRangePickerComponent`, `DateTimePickerComponent`, `MonthPickerComponent`, `YearPickerComponent`, `TimePickerComponent`, `TimeAllocationComponent` (untracked addition) | Design Studio `_datetime`; timetable forms; academic years |
| Overlays | `DialogComponent`, `ConfirmDialogComponent`, `DrawerComponent`, `SheetComponent`, `PopoverComponent`, `TooltipComponent`, `ActionMenuComponent` | Shared confirm: `app/views/shared/_app_confirm_dialog.html.erb` + `app/javascript/es/confirm.js` + `app_confirm_controller.js` |
| Feedback | `AlertComponent`, `BadgeComponent`, `TagComponent`, `ProgressComponent`, `SpinnerComponent`, `SkeletonComponent`, `EmptyStateComponent` | Flash/alerts; empty directories |
| Data | `DataTableComponent`, `PaginationComponent` | Design Studio tables demo; directories |
| Media / misc | `AvatarComponent`, `AvatarGroupComponent`, `IconComponent`, `DividerComponent`, `FileUploaderComponent` | Profiles, team, uploads |

**Feature-specific (not parallel design system):** marketing Stimulus demos; timetable page ERB; academic wizard partials; directory chrome CSS; persona/family layouts.

### Stimulus controllers (product-relevant)

`app/javascript/controllers/` — including `workspace_shell_controller`, `wizard_steps_controller`, `dialog_controller`, `app_confirm_controller`, `select_controller`, `selection_group_controller`, `time_picker_controller`, `date_*_controller`, `form_submission_controller`, `institution_sync_controller`, `tabs_controller`, `drawer_controller`, `sheet_controller`, `tooltip_controller`, `loading_button_controller`, `theme_controller`, etc.

Shared JS utilities: `app/javascript/es/{confirm,announce,focus_trap,overlay_manager,picker_common,positioning,date_utils,money,phone_meta,id}.js`.

### Typography / colour / spacing

Documented in tokens + `ED2_DESIGN_SYSTEM_SPEC.md` / `ED2_DESIGN_TOKEN_REFERENCE.md`. Product CSS uses `--es-*` custom properties. Do not introduce a second palette for scheduling UI.

### Animation / a11y

`docs/design/ED2_ACCESSIBILITY_AND_MOTION_STANDARDS.md`. Prefer existing motion tokens; respect `prefers-reduced-motion` patterns already in CSS.

### Toast notifications

**Gap:** formal Toast / Notification Centre UI marked **later** (ED2-01D) in `ED2_COMPONENT_INVENTORY.md`. Current pattern: auth/workspace flash banners + alerts. Prefer `Ui::AlertComponent` / existing flash until toast ships.

### Wizard navigation

**Gap:** dedicated Wizard shell component marked **later** (ED2-01C). Existing patterns to reuse:

- `app/javascript/controllers/wizard_steps_controller.js`
- `app/views/workspace/shared/_modal_wizard.html.erb`
- `app/views/workspace/academic_years/_wizard.html.erb`
- Form wizard CSS classes in `edusentrix-cards.css` / workspace CSS (`es-form-wizard*`)

---

## C. Approved UI reference screens

| Screen | Route (typical) | Primary sources | Screenshots / evidence |
|--------|-----------------|-----------------|------------------------|
| Design Studio | `/design-studio`, `/design-studio/:section` | `app/views/design_studio/**` | `docs/acceptance/ED2-01A/screenshots/` |
| Workspace home | `/workspace` | `app/views/workspace/show.html.erb`, card components, `edusentrix-cards.css` | Owner card refinements in working tree |
| Academic years wizard | `/workspace/academic_years` | `_wizard.html.erb` | Academic acceptance under `docs/acceptance/` |
| Education levels | `/workspace/education_levels` | configure forms, selection groups | — |
| Subjects / offerings | `/workspace/subjects` | `_form`, `_offerings_setup_form` | — |
| Students / guardians / staff | `/workspace/students`, `/guardians`, `/staff_members` | directory + profile CSS | ED2-04 acceptance |
| Team & invitations | `/workspace/team`, `/workspace/invitations` | invitation forms, selection cards | — |
| Timetable overview | `/workspace/timetable` | `timetable/overview/show` | ED2-07B reports |
| Timetable calendars / slots / requirements / availability / rooms | nested under `/workspace/timetable/...` | `app/views/workspace/timetable/**` | ED2-07B configuration report |
| Solutions / billing | `/workspace/solutions`, billing paths | commercial checkout evidence | `docs/acceptance/ED2-06/*.png` |
| Communications | `/workspace/communications` | — | `docs/acceptance/ED2-05/` |
| Family portal | `/family` | `app/views/family/**`, `layouts/family.html.erb` | ED2-07P reports |
| Auth / onboarding | sign-in / OTP flows | `edusentrix-auth.css`, OTP component | ED2-03 reports |

**Owner-created refinements to preserve (working tree):** card system and home composition; confirm dialog host (`shared/_app_confirm_dialog`, `es/confirm.js`); dialog/action-menu polish; workspace shell/sidebar/account menu; staff member show; timetable model/view refinements; persona/family surfaces; CSS updates in `edusentrix-cards.css` / `edusentrix-workspace.css` / `edusentrix-advanced.css`.

---

## D. Frontend architecture

| Topic | Practice |
|-------|----------|
| Stack | Rails 8 + Hotwire (Turbo + Stimulus) + importmap + ViewComponent + Tailwind build |
| Turbo | Drive navigation; frames used in Design Studio table demos and selected flows; Streams for institutional sync / refresh patterns (`institution_sync_controller`) |
| Stimulus | One controller per concern; `data-controller` kebab names matching file names; shared overlay stack via `es/overlay_manager` |
| Live updates | Institution sync dirty banner; selected realtime acceptance under ED2-04-H4; Action Cable present |
| Validation | Server authoritative; field errors + flash; client assist on pickers/forms without duplicating business rules |
| Responsive | Workspace shell collapse + mobile nav; card/grid breakpoints in CSS; Design Studio documents patterns |
| Accessibility | Focus traps for dialogs; tooltip/`aria-*` patterns; keyboard menus (`action_menu`); standards doc above |
| Theming | Light product UI; `theme_controller` present — dark mode not the product default |

---

## E. Scheduling architecture (existing only)

### Timetable domain

See §A tables and `docs/architecture/ED2_TIMETABLE_DOMAIN_ARCHITECTURE.md`, `docs/specs/ED2_TIMETABLE_SPEC.md`, `docs/architecture/ED2_TIMETABLE_GENERATION_ENGINE_DECISION.md` (Ruby + optional CP-SAT approved; **not implemented**).

### Calendar / availability / rooms / academics

- Calendar binds school + academic year + teaching days.
- Time slots currently carry period geometry after School Day removal.
- Teacher availability and rooms are first-class Timetable resources.
- Lesson requirements + teaching assignments + effective subject offerings feed readiness and generation input.
- Academic context: `AcademicYear`, `EducationLevel`, `ClassSection`, `Subject` / offerings (outside `Timetable::` namespace).

### Time representation

- Local civil times / weekday indices in Timetable models; generation input emits `teaching_intervals` derived from configured slots (no School Day structure payload).

### Conflict detection / snapshots / versioning

- `ConflictDetector` + `Conflict` model.
- `GenerationInputBuilder#persist_snapshot!` → `Timetable::Version` immutable JSON.
- Schema versioning via `schema_version` field.

### Authorization / entitlements

- `Timetable::Access`, `Authorization::{PermissionCatalogue,RoleCatalogue}`, `Capabilities::Matrix`, navigation registry gating.
- Tenant scoping via organisation/school on all Timetable models.
- Persona shells (owner/admin/teacher/family) per ED2-07P — fail-closed family portal.

**Do not implement new scheduling in this export.**

---

## F. Design-system reuse recommendations (future School Day / week setup)

| Future UX need | Reuse first | Gap? |
|----------------|-------------|------|
| Adaptive one-question setup | `HeroCardComponent` + `CardComponent`; `SelectionCard`/`SelectionGroup`; `wizard_steps_controller` / `_modal_wizard` patterns; Back/Continue via `ButtonComponent` | Dedicated wizard shell component (later) — compose with existing cards rather than new system |
| Operating-day selection | Checkbox/selection chips patterns (`SelectionGroup`, day chip CSS if reintroduced carefully from cards CSS conventions) | Prefer Design Studio selection primitives |
| Named routines | `TextFieldComponent` + suggestion buttons (`Button` ghost/sm) | — |
| Time / duration | `TimePickerComponent`, number `TextField`, `TimeAllocationComponent` | Ensure duration UX uses existing field+hint/error |
| Multiple activities / breaks / meals | Dynamic lists via Stimulus + `Card`/`Details` rows; confirm destructive remove with `ConfirmDialog` / `es/confirm` | No drag-reorder primitive — keep add/edit/remove |
| Live daily timeline | Timeline list patterns historically in cards CSS; `DetailsCard` / custom ol with token colours | Dedicated timeline ViewComponent **gap** — build with tokens/CSS, not a new brand |
| Weekly calendar | Grid compositions in Design Studio; Timetable overview as scheduling reference | Full week calendar component **gap** |
| Time breakdown | `StatCard` / `SummaryRow` / definition lists in `DetailsCard` | — |
| Conflict visualization | `AlertComponent` tone danger/warning; structured lists | Rich overlap diagram **gap** — keep plain language + alerts first |
| Double-period controls | `Select`/`SelectionCard` + confirm | — |
| Review / confirmation | `DetailsCard`, checklist cards, existing review panels (invitations created, academic review, Timetable validate/snapshot CTAs) | — |

**Rule:** Extend Modern Violet + existing ViewComponents. Do **not** invent a parallel design system or chat-bubble aesthetic.

---

## Archive package contents (expected)

Included trees: `app/`, `config/` (excluding secrets), `db/`, `lib/`, `test/`, `docs/`, `design_tokens/`, `bin/`, `public/` (non-secret assets), `Gemfile*`, package lockfiles if present, README/guidance, CSS/JS/components as listed.

Excluded: `.git/`, `.env*`, `config/master.key`, `config/credentials.yml.enc`, `log/`, `tmp/`, `storage/`, `node_modules/`, `vendor/bundle/`, dumps, personal uploads.

Manifest path inside package: `docs/exports/ED2-07S-PRE_REPOSITORY_MANIFEST.md`.

---

## External reviewer quick start

1. Unzip archive; open `docs/exports/ED2-07S-PRE_REPOSITORY_MANIFEST.md` (this file).
2. Read `docs/design/ED2_DESIGN_SYSTEM_SPEC.md` + `ED2_COMPONENT_INVENTORY.md` + `ED2_COMPONENT_USAGE_GUIDE.md`.
3. Browse Design Studio section templates under `app/views/design_studio/`.
4. Review Timetable under `app/models/timetable`, `app/services/timetable`, `app/views/workspace/timetable`.
5. Treat `docs/reports/ED2-07B-PLUS-RESET_*.md` as authoritative for School Day removal; treat prior 07B+ designer specs as **historical only**.
