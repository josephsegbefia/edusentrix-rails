# ED2 — Design Studio acceptance plan

**Status:** ED2-01A foundation **ACCEPTED & CLOSED** (2026-12-08, M8) · **ED2-01B implemented — awaiting owner acceptance** · ED2-01C+ not started

## Purpose
Interactive authoritative visual reference for web + mobile token alignment before Rails UI proliferation.

## ED2-01A accepted (baseline)

Owner PASS **74/74** across M1–M7 + M3-H1. Covered: Modern Violet brand, light + refined Violet Midnight dark, foundational components/states demos, loading/feedback, responsive, a11y/performance (owner acceptance ≠ formal WCAG certification), token export (CSS/TS), Design Studio shell without production/school data.

**M3 path:** Dark visual quality initially held → M3-H1 premium dark refinement → owner PASS.

## ED2-01B — pending owner acceptance

Implemented in Studio and documented in `ED2_ADVANCED_COMPONENT_CONTRACTS.md` / `ED2-01B_COMPLETION_REPORT.md`:

- Selection (select, combobox, multi, dependent, async demo, action menu)
- Date/time (civil + zoned date-time contract)
- Overlays (dialog, confirm, drawer, sheet, popover, tooltip)
- Data table (Turbo frame demo, **page-only** bulk selection)
- Phone, currency, OTP (assistive client contracts)
- File uploader (simulated progress)

**Owner should verify:** light and dark on each section; keyboard paths on representative controls; 390px mobile for selection/date/overlays; console clean; screenshots to `docs/acceptance/ED2-01B/`.

Automated gate: `50` tests, `147` assertions, `0` failures (includes 01A regression).

## Still required in later slices (ED2-01C+)

Stepped wizards with draft/resume · mature toast vs notification vs task centre · persona shells (owner/admin/bursar/teacher/parent) · Timetable-only vs Finance-only nav · expanded motion (01C) · additional keyboard/system test coverage · mobile-width compositions beyond current demos.

## Acceptance
Owner visual sign-off per slice; a11y checklist; token export usable by Rails/Tailwind; no production data; no live SMS/email. Prototypes do not prove durable jobs or realtime.

## Exit → ED2-02
Requires completed ED2-01 Studio slices through **owner acceptance** of remaining controls/shells (01B → 01C → 01D → … as scheduled); approved tokens + component API list + priority screen mock flows attached to ledger. **ED2-01A alone does not authorize ED2-02.** **ED2-01B alone does not authorize ED2-01C.**