# ED2-07S — UI Reuse Map

**Status:** Updated for ED2-07S-R1 visual Daily Schedules (questionnaire shell superseded as primary)  
**Binding rule:** `.cursor/rules/edusentrix-ui-standard.mdc`  
**Do not:** invent a parallel design system or standalone prototype app.

This document maps School week / Daily Schedules UI onto **existing** EduSentrix components. Primary composition is hub cards + chronological editor (owner visual references 2026-12-11), not one-question adaptive cards.

---

## 1. Authoritative design references

| Asset | Path |
|-------|------|
| Tokens | `design_tokens/tokens.json` |
| Spec / inventory / usage | `docs/design/ED2_DESIGN_SYSTEM_SPEC.md`, `ED2_COMPONENT_INVENTORY.md`, `ED2_COMPONENT_USAGE_GUIDE.md` |
| Contracts / a11y / motion | `ED2_ADVANCED_COMPONENT_CONTRACTS.md`, `ED2_ACCESSIBILITY_AND_MOTION_STANDARDS.md` |
| Design Studio | `/design-studio` → `app/views/design_studio/**` |
| Cards / workspace CSS | `app/assets/stylesheets/edusentrix-cards.css`, `edusentrix-workspace.css`, `edusentrix-advanced.css` |

---

## 2. Screen composition pattern

**Recommended layout** (matches home / academic patterns, not a chat UI):

1. `Ui::HeroCardComponent` — product framing (“School week”)
2. Main column: one question in `Ui::CardComponent` / structured card
3. Aside: live preview card (sticky on desktop)
4. Footer actions: Back (ghost) + Save and exit (secondary) + Continue (primary) via `Ui::ButtonComponent`
5. Findings: `Ui::AlertComponent` + `Ui::FieldErrorComponent`

**References to inspect (current files):**

- `app/views/workspace/show.html.erb`
- `app/views/workspace/academic_years/_wizard.html.erb`
- `app/views/workspace/subjects/_offerings_setup_form.html.erb`
- `app/components/workspace/modal_wizard_component.rb`
- `app/views/workspace/shared/_modal_wizard.html.erb`
- `app/views/shared/_app_confirm_dialog.html.erb`
- `app/javascript/es/confirm.js`

**Wizard note:** `Workspace::ModalWizardComponent` and fixed step rails are **visual/interaction references**. Adaptive School week navigation must **not** be forced into fixed-step-only logic. Reuse dialog/card/button language; drive steps from the question catalogue.

---

## 3. Component reuse matrix

| Interaction | Reuse | Notes |
|-------------|-------|-------|
| Approach / yes-no / duration choices | `Ui::SelectionCardComponent`, `Ui::SelectionGroupComponent` | Design Studio `_selection` |
| Operating days / multi day | Selection group or checkbox family (`Ui::CheckboxComponent`) with day-chip styling consistent with cards CSS | Avoid new brand colours |
| Who follows (campus/levels) | `Ui::SelectComponent`, `Ui::MultiSelectComponent` | Match offerings / education-level forms |
| Routine name | `Ui::TextFieldComponent` + ghost suggestion buttons | |
| Times | `Ui::TimePickerComponent` | Prefer over raw inputs where API fits |
| Duration numeric | `Ui::TextFieldComponent` type number + hints | |
| Time breakdown bar | **`Ui::TimeAllocationComponent`** | Exists — categories teaching/activities/breaks/meals/transitions/free. **Reuse before inventing another** |
| Stats / metrics | `Ui::StatCardComponent`, `Ui::SummaryRowComponent` | |
| Review facts | `Ui::DetailsCardComponent` | |
| Errors / warnings | `Ui::AlertComponent`, `Ui::FieldErrorComponent`, `Ui::FieldHintComponent` | |
| Destructive remove | `Ui::ConfirmDialogComponent` + `es/confirm` | |
| Loading / empty | `Ui::SpinnerComponent`, `Ui::SkeletonComponent`, `Ui::EmptyStateComponent` | |
| Page chrome | `Ui::PageHeaderComponent`, `Ui::SectionHeaderComponent`, `Ui::BreadcrumbsComponent` | Or established hide-header + Hero pattern |
| Overflows / menus | `Ui::ActionMenuComponent` | Edit sections |
| Icons | `Ui::IconComponent`, `Ui::IconBadgeComponent` | Existing set only |

Inspect each component’s **actual API** before wiring; inventory presence ≠ fit.

---

## 4. Timetable surfaces (existing)

Reuse Timetable configuration UX as the reference for scheduling **admin** density:

- `app/views/workspace/timetable/overview/show.html.erb`
- Calendar / time slot / requirement / availability / room forms under `app/views/workspace/timetable/**`

Core School week should feel lighter (guided cards), Timetable denser (tables/forms) — same tokens.

---

## 5. Genuine component gaps (only if needed)

| Gap | Why existing is insufficient | Extension rule |
|-----|------------------------------|----------------|
| **Daily schedule timeline** | No shared chronological activity list component; TimeAllocation is a **summary bar**, not a timeline | New `Ui::ScheduleTimelineComponent` (or workspace-level) using tokens, policy colours, text labels (not colour-alone) |
| **Weekly clock-aligned overview** | No week grid comparing different day shapes | New `Ui::WeekScheduleComponent` — Design Studio example required |
| **Overlap comparison** | Alerts can state the problem; visual two-interval compare helps Scenario E | Prefer composing timeline + alert first; add small overlap callout component only if composition fails |
| **Adaptive question shell** | Cards + buttons cover most; optional thin layout helper | Prefer page partials first; extract shared component only after second use |

**Do not** create a feature-specific component library under `school_day/` or `scheduling/ui` that forks cards/buttons.

---

## 6. Live preview (Hotwire)

- Stimulus controller for debounce on time/number inputs
- Server preview endpoint (authorized) returns timeline HTML / metrics / findings (Turbo Frame or Stream)
- Ignore stale responses (request sequence token)
- Authoritative validation remains server-side
- “Saved” only after successful persist

No external AI.

---

## 7. Responsive behaviour

| Viewport | Behaviour |
|----------|-----------|
| Desktop | Two-column question + sticky preview |
| Tablet | Stack preview under question or collapsible summary |
| ~390px mobile | Question first; compact week strip; expand full timeline |

Follow existing workspace shell collapse / mobile nav. Do not shrink the desktop layout blindly.

---

## 8. Visual acceptance requirements (for later implementation)

Before claiming UI complete:

- Side-by-side with home cards, academic wizard, Design Studio selection/datetime
- Desktop, laptop, tablet, 390px
- Focus, keyboard, loading, error, recovery
- Browser screenshots as evidence
- No unverified “looks fine” claims

Plain English copy only in customer UI (see product spec).
