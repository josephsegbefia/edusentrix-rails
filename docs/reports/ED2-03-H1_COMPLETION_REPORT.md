# ED2-03-H1 — Consolidated Authentication and Onboarding Refinement

**Date:** 2026-12-08  
**Scope:** Corrective checkpoint after owner manual ED2-03 testing  
**Status:** Ready for focused owner retest (GO for ED2-03 final acceptance pending retest)

---

## Owner feedback disposition

| Feedback | Disposition |
|---|---|
| Premium reusable selection cards | **Done** — `Ui::SelectionCardComponent` + `Ui::SelectionGroupComponent` |
| Solution interests premium cards + count | **Done** — optional, no entitlements |
| Institutional structure premium cards | **Done** — independent default preserved |
| Stable onboarding layout | **Done** — progress chrome + stretch panels; illustrations preserved |
| Wizard progress / Back / Continue / Save & exit | **Done** — server-side save & exit signs out with retained draft |
| Onboarding resume discrepancy | **Root-caused and fixed** — see below |
| Country + searchable timezone | **Done** — friendly labels, canonical IDs persisted |
| Review humanization + confirmation card | **Done** — server confirmation enforced |
| Personalized welcome | **Done** — owner first name + school name |
| Auth header by signed-in state | **Done** |
| Invited users “Onboarding: In progress” | **Fixed** — presentation + routing distinction |
| Hide Switch school when one context | **Done** — operable memberships only |
| Invitation form / success / invalid states | **Done** |
| Dev Lab invitation URL + copy | **Done** — local origin only |
| Remove ED2-04 / engineering copy | **Done** on auth/workspace surfaces |
| Preserve existing records | **Honored** — no DB reset; Greenfield retained |
| No ED2-04 / DEP-01 / commit / deploy / SMS | **Honored** |

### Already-passed owner manual tests (do not require full re-run)

- Horizon International Academy created; James Mensah as School Owner  
- Simulated OTP; complete onboarding; workspace entry; logout/protected redirect; subsequent sign-in  
- Staff invitation create/accept (separate browser); replay rejection  
- Dev Lab persona switching; multi-school context + role switching  
- Greenfield Academy draft school name retained across sessions  

---

## Root cause — onboarding resumption discrepancy

**Observed (owner):** After saving Greenfield Academy and interrupting, a later session opened on **Institutional structure** instead of **Country configuration**. School name was retained.

**Live draft inspection (pre-fix):**

- `current_step = institutional_structure`
- `payload.school_details.school_name = "Greenfield Academy"`
- `payload.country_configuration = { country_code: "GH", timezone: "Africa/Accra", education_note: "" }`
- No `_progress.completed` markers existed

**Cause:**

1. Step Continue always wrote the step payload and advanced `current_step` by one.
2. Country/timezone fields were **prefilled with defaults** in the UI.
3. Submitting Country with those defaults (easy to do unconsciously) stored a “completed” country payload and advanced to Institutional structure.
4. Resume used `current_step` only — there was **no explicit completed-step ledger**, and defaults were indistinguishable from intentional completion.

**Fix:**

- Persist `_progress.completed` as the source of truth.
- `Continue` validates + marks complete + advances to first incomplete step.
- `Save & exit` persists without marking complete or advancing, then signs out with a clear notice.
- Viewing a step does not complete it; URL jumps past incomplete steps are rejected.
- Legacy hydrate: default-only GH/Accra country **without** later structure is **not** treated as completed.
- Greenfield after hydrate now resumes at **`country_configuration`** with school name preserved (verified in development).

---

## Reusable components introduced / improved

| Component | Purpose |
|---|---|
| `Ui::SelectionCardComponent` | Premium single/multi selectable card (icons, accents, check indicator, a11y input) |
| `Ui::SelectionGroupComponent` | Fieldset group, optional selected count, responsive columns |
| `selection-group` Stimulus controller | Selected-state sync + live count |
| `onboarding-review` Stimulus controller | Disables Create until confirmation selected |
| `clipboard` Stimulus controller | Dev Lab “Copy invitation link” |
| Lucide icons extended | `school`, `building-2`, `messages-square`, `calendar-check`, `shield-check`, `party-popper`, `copy`, … |
| `Onboarding::Wizard` | Completed-step ledger, save/continue/resume, catalogues for interests/structure/timezones |
| `Authorization::RoleCatalogue.label_for` | Customer-facing role labels (`Parent/Guardian`) |

---

## Functional corrections (summary)

1. Premium selection cards on structure, interests, review confirmation  
2. Solution interests catalogue with icons/accents + selected count; optional; no commercial side effects  
3. Searchable country + timezone selectors; Ghana shows `Accra — GMT (UTC+00:00)` while storing `Africa/Accra`  
4. Review shows Ghana / Independent school / solution titles / friendly timezone; Edit links; confirmation card; server enforcement  
5. Welcome: “Welcome to EduSentrix, {name}!” + school name + Open workspace  
6. Auth header: signed-out → Sign in / Register; signed-in onboarding → name + Sign out  
7. Workspace: invited members no longer show misleading school-setup “In progress”; switcher hidden when ≤1 operable context  
8. Invitations: polished form, role descriptions, success state, accepted → Sign in CTA  
9. Dev Lab deliveries: full invitation URL from local origin + copy action  
10. Customer copy scrubbed of ED2-04 / engineering placeholders on workspace/auth surfaces  

---

## Screenshots

Stored under `docs/reports/screenshots/ed2-03-h1/`:

| File | What it shows |
|---|---|
| `onboarding_country_resume.png` | Greenfield resume at Country (Daniel Osei) |
| `onboarding_country_mobile_390.png` | Same step ~390px width |
| `onboarding_structure.png` | Premium structure cards |
| `onboarding_interests.png` | Premium interest cards + count |
| `onboarding_review.png` | Review + confirmation card |
| `workspace_owner.png` | Horizon workspace; School setup Completed; no switcher |
| `sign_in_desktop.png` / `sign_in_mobile_390.png` | Auth entry |

---

## Automated verification

| Gate | Result |
|---|---|
| `bin/rails test` | **208 runs, 955 assertions, 0 failures, 0 errors, 0 skips** |
| New/updated coverage | Resume/hydrate, save & exit, invited sign-in routing, unauthorized context switch, confirmation/idempotent provision, selection cards, registration/browser flows |
| Brakeman (`-w2`) | **0 warnings** |
| `bundler-audit` | ViewComponent **3.27.0 / GHSA-8qw7-6phv-7q6p** — existing disposition unchanged (hosted deploy gate still applies) |
| `bin/rails design_tokens:check` | **OK (no drift)** |
| `bin/rails tailwindcss:build` | **OK** |
| External SMS/email | Still disabled / simulated |
| Dev Lab | Local-only; not expanded beyond deliveries usability |
| DB records | Not reset; Horizon / James / Greenfield / demos preserved |

---

## Focused owner retest (recommended)

Do **not** re-run the full prior checklist. Please verify:

1. **Greenfield resume** — sign in as the unfinished owner → lands on **Country and timezone**; school name still Greenfield Academy.  
2. **Save & exit** — edit a field, Save & exit → signed out; sign back in → same step with retained values.  
3. **Structure + interests cards** — selection, keyboard focus, selected count.  
4. **Timezone** — Ghana shows Accra friendly label.  
5. **Review** — human labels; Create disabled until confirmation card selected; create still idempotent.  
6. **Welcome** — personalized name + school.  
7. **Invited admin/teacher/parent** — workspace does **not** show School setup In progress; sign out / sign in stays in workspace.  
8. **Single-school workspace** — no “Switch school context”. Multi-school Mensah persona still shows switcher with Parent/Guardian label.  
9. **Dev Lab deliveries** — full invitation URL + copy.  
10. **Mobile ~390px** — onboarding country step readable, no horizontal overflow.

---

## Remaining limitations

- Full operational dashboard remains **ED2-04** (intentionally omitted).  
- Live SMS/email still off; invitations/OTP simulated.  
- Timezone catalogue currently one primary zone per approved country (architecture supports multi-zone lists).  
- Country→timezone dependent filtering is catalogue-driven defaults (not a live dependent async control yet).  
- ViewComponent advisory disposition unchanged pending hosted deploy gate.  
- No commit/push/deploy performed.

---

## GO / NO-GO

| Decision | Recommendation |
|---|---|
| **ED2-03 final acceptance** | **GO pending focused retest above** |
| **ED2-04** | **NO-GO** — not started |
| **ED2-DEP-01A/B/C** | **NO-GO** — not started |
| **External messaging / infra / deploy / commit** | **NO-GO** |

---

## Restart note

Owner-managed server on `:3000` was not terminated. If CSS/JS look stale after pull-in of this worktree state, hard-refresh the browser; restart only if `bin/dev` is not already running:

```bash
export DATABASE_URL=postgres://edusentrix:edusentrix@127.0.0.1:55432/edusentrix_rails_development
export DEV_LAB_ENABLED=true
bin/dev
```

---

*Stop for consolidated owner review.*
