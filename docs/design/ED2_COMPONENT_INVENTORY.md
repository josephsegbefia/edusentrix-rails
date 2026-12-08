# ED2 — Component inventory

**Baseline:** ED2-01A **CLOSED** (2026-12-08, M8). **ED2-01B** advanced controls implemented — **awaiting owner acceptance** (M1 selection defects open; M1-H1 corrective work delivered). **ED2-WEB-01 CLOSED**. **ED2-WEB-02** solution pages use Button/layout tokens; marketing Stimulus (`marketing-nav`, `marketing-persona`, `marketing-reveal`, `marketing-solutions`, `marketing-demo-*`); native FAQ `<details>`; Solutions mega-menu is marketing-specific (not the ED2-01B select).  
**Legend:** `done` = shipped in repo · `later` = future slice · `n/a`

| Component | Status | Notes |
|---|---|---|
| Button / IconButton / Loading button | done | `Ui::ButtonComponent`, loading via Stimulus |
| Link | done | |
| Text/Number/Textarea/Search inputs | done | number via type |
| Label / hint / error | done | |
| Checkbox / Radio / Switch | done | |
| Card / Divider | done | |
| Avatar / Avatar group | done | |
| Badge / Tag | done | |
| Statistic card | done | |
| Alert / Banner | done | banner variant flag |
| Progress / Spinner / Skeleton | done | |
| Empty state | done | |
| Tabs / Breadcrumbs | done | |
| Page / Section headers / Container | done | |
| Icon | done | Lucide-compatible subset |
| Select / Combobox / Multi-select | done | **ED2-01B** — `Ui::SelectComponent` family + `ActionMenuComponent` |
| Date / Date-range / Month / Year / Time / Date-time | done | **ED2-01B** — custom pickers; civil vs zoned contract |
| Dialog / Confirm / Drawer / Sheet / Popover / Tooltip | done | **ED2-01B** — `OverlayManager` stack |
| Data table | done | **ED2-01B** — page selection scope; Turbo frame demo |
| Phone / Currency / OTP inputs | done | **ED2-01B** — assistive E.164 + decimal money |
| File uploader | done | **ED2-01B** — simulated upload progress |
| Toast / Notification / Task Centre UI | later | ED2-01D |
| Wizard shell | later | ED2-01C |
| Command palette | later | ED2-01C |
| Persona application shells | later | ED2-01E |

Contracts: `ED2_ADVANCED_COMPONENT_CONTRACTS.md`