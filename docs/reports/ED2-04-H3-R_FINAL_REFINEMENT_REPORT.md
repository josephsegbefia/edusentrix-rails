# ED2-04-H3-R — Final Refinement Report

**Date:** 2026-12-09  
**Checkpoint:** Consolidated corrective refinement after owner H3 review  
**Status:** Ready for consolidated owner acceptance  
**Next phase:** Do **not** begin ED2-04H until owner accepts this checkpoint

---

## 1. Institutional UX architecture

Backend hierarchy unchanged: **Organisation → School → Campus**.

Persisted `organisations.governance_mode`:

| Value | Meaning |
|---|---|
| `independent_school` | Organisation exists for tenancy; ordinary UX is school-focused |
| `educational_organisation` | Multi-school governance capabilities remain available even with one school |

Written from onboarding (`independent` / `multi_school`). Existing rows backfilled: default `independent_school`; promote to `educational_organisation` when an active organisation-scoped membership or onboarding `multi_school` provision exists.

`Institutions::Experience` combines governance mode, membership scope, campus counts, and Gate permissions. School count alone never decides governance.

---

## 2. Adaptive navigation

`Navigation::Registry` uses `Institutions::Experience`:

| Experience | Nav behaviour |
|---|---|
| Independent, one campus | Hide Organisation; **School profile** replaces Schools directory; hide Campuses (manage on profile) |
| Independent, multi-campus | School profile + Campuses |
| Educational organisation (org-scoped) | Organisation + Schools + Campuses |
| School-scoped admin in edu org | School profile (+ Campuses if multi); hide Organisation / Schools directory |

Membership switcher still appears only when multiple eligible memberships exist. Nav visibility is not authorization — ResourceScope / Gate still enforce server access.

Hero shortcuts on School Profile adapt the same way (no “All schools” for independent schools).

---

## 3. School Profile

- Tabbed sections: General, Contact, Address, Branding, Country & timezone, Curriculum, Campuses, Growth.
- Edit profile modal preserved (logo, validation, audit, tenant isolation).
- Dashboard “Confirm school profile” opens `?edit=1` when incomplete.
- Single-campus consolidation + informational Growth panel (no auto-escalation, no commercial quotas).
- Country vs curriculum clarified on Locale/Curriculum tabs.

---

## 4. Dashboard refinements

- **Essential setup** bucket first (profile, campus, team).
- Academic setup rail labeled optional for Core-only schools.
- Saved interests separated from **Active entitlements**.
- Quick actions: Edit profile with `edit=1`; Add class vs Create academic year prerequisite.
- No fake metrics / unimplemented solution CTAs.

---

## 5. H3 findings dispositions (H3-R recheck)

| ID | Disposition | Evidence |
|---|---|---|
| H3A-06 | **Corrected** (reconfirmed) | Dead draft reuse removed; bulk creator duplicate-name skip |
| H3A-08 | **Corrected** (reconfirmed) | `assign_draft_for_section!` binds by section id |
| H3B-11 | **Corrected** (reconfirmed) | Strong params omit `:status` |
| H3B-12 | **Corrected** (reconfirmed) | `TeachingAssigner.sync_class_teacher!` after bulk create |
| H3B-05 | **Corrected** | Pack copy + `curriculum_note_for`; lifecycle spec documents GH/NG only |
| H3E-01 staff | **Corrected** | Staff CSV preview/confirm; subjects/homerooms ignored |
| Nav solution_key | **Aligned** | Core items remain `nil`; entitlement gate path retained; capability matrix unchanged as source of solution operate keys |
| Full H3A–F register | **Corrected** rows retained; no reopen from source inspection |

---

## 6. Residual issue closure evidence

- Staff import preview non-mutating + confirm path: `workspace_staff_directory_test`
- Adaptive experience/nav: `institutions/experience_test`, `navigation/adaptive_registry_test`
- Storage upload IO materialization: reduces Active Storage flakiness under `:test`
- Selenium: both previously skipped browser tests **executed green** in this environment

---

## 7. Full test totals

| Suite | Result |
|---|---|
| Rails full | **321 runs, 1635 assertions, 0 failures, 0 errors, 0 skips** |
| Selenium `AuthOnboardingBrowserTest` + `SelectGeometryBrowserTest` | **2 runs, 21 assertions, 0 failures, 0 skips** |
| Brakeman | **0 warnings** |
| Design tokens | **OK (no drift)** |
| bundler-audit | **ViewComponent GHSA-8qw7 retained (tracked)** |

---

## 8. Selenium skip disposition

| Test | Prior | H3-R |
|---|---|---|
| `AuthOnboardingBrowserTest#test_browser_registration_onboarding_and_invitation_acceptance` | Env skip risk | **Passed** |
| `SelectGeometryBrowserTest` (select geometry browser coverage) | Env skip risk | **Passed** |

No assertions weakened. Chromedriver available in this run; retain headless Chrome as CI dependency.

---

## 9. Security advisory status

| Item | Status |
|---|---|
| ViewComponent 3.27.0 GHSA-8qw7-6phv-7q6p | **TRACKED** — upgrade `>= 4.14.0` deferred (major); hosted release gate retained |
| Child identities / account recovery / privileged step-up / ownership transfers / financial authority / live communications | **Unresolved by design** — separate gates |

---

## 10. No-fake-data compliance

- No `demo:seed` against owner development DB.
- No truncation/reset of development data.
- Owner Test School and existing institutions preserved.
- Automated fixtures used isolated `edusentrix_rails_test` only.
- Migration backfill only set `governance_mode` metadata — no fabricated operational records.

---

## 11. Screenshots / owner review URLs

Owner-managed local server should be restarted/refreshed by the owner to pick up CSS/font and migration changes (agent did not terminate owner processes).

**Review URLs (local):**

- Home / dashboard: `/workspace`
- School profile: `/workspace/schools/:id`
- Schools directory (edu org only): `/workspace/schools`
- Organisation (edu org org-scope only): `/workspace/organisation`
- Campuses: `/workspace/campuses`
- Design studio typography: `/design_studio` (Outfit + Source Sans 3)

Desktop/tablet/mobile: verify adaptive nav + School Profile tabs + dashboard essential/academic buckets after owner refresh. Application-exclusive empty-state artwork unchanged; Growth panel uses existing iconography (no marketing art reuse).

---

## 12. Remaining genuine blockers

1. ViewComponent major upgrade before public production.
2. Student promotion policy (documented H3 boundary).
3. Commercial packaging / free-plan quotas remain ED2-06.
4. Multi-school expansion from independent school is informational only until authorized restructuring product exists.

---

## 13. GO / NO-GO

**GO for consolidated owner acceptance of ED2-04-H3 + H3-R.**

**NO-GO for ED2-04H / ED2-05** until owner explicitly accepts this checkpoint.

Preserve premium UI (Outfit / Source Sans 3, back link, Modern Violet light shell).
