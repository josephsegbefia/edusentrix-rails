# ED2-02A–C Targeted Security Review

**Date:** 2026-12-08  
**Scope:** Reported findings before consolidated owner acceptance  
**Recommendation:** **GO** for owner acceptance of ED2-02A–C  
**ED2-02D–F:** not started

---

## 1. ViewComponent / GHSA-8qw7-6phv-7q6p

| Item | Finding |
|---|---|
| Installed | **view_component 3.27.0** (`Gemfile`: `~> 3.21`) |
| Advisory | **GHSA-8qw7-6phv-7q6p** (incomplete fix follow-on to **CVE-2026-54497**) |
| Severity | Medium (CVSS 6.8) |
| Issue class | Reused component instance can leak `with_content` / slot state across renders |
| Official 4.x patch | `>= 4.14.0` |
| Compatible 3.x patch before major upgrade? | **Yes — already on it.** CVE-2026-54497 marks `< 4.0.0` as **unaffected**. 3.x received a backport; **3.27.0** is the 3.x release that backports GHSA-8qw7-6phv-7q6p. |
| bundler-audit | Flags 3.27.0 because advisory YAML only lists `patched_versions: ">= 4.14.0"` and omits 3.x unaffected/patched ranges — **advisory-db over-match**, not evidence that 3.27.0 lacks the backport. |
| Related 3.x advisories | CVE-2026-44836 / CVE-2026-44837 patched in `>= 3.25.0, < 4.0.0` — **satisfied by 3.27.0**. Those concern ViewComponent **preview / system-test** entry points; EduSentrix does not expose VC preview routes. |
| EduSentrix applicability | **Low.** Components are constructed per render (`Ui::*Component.new`); no app-level memoized/reused component instances or `with_content` cross-request caching found. |

**Action taken:** No major upgrade (would be 3.x → 4.14+, speculative and out of scope). Remain on 3.27.0. Track advisory-db accuracy; schedule deliberate 4.x evaluation separately if desired.

---

## 2. Brakeman Design Studio dynamic render

**Before:** Medium “Dynamic Render Path” on `render "design_studio/sections/#{params…}"`.

**Verification:** Controller already coerced unknown sections to `overview`, but Brakeman correctly distrusts string interpolation from request-derived values.

**Correction:** Introduced static `SECTION_PARTIALS` allowlist; controller sets `@section_partial` only from that hash; view renders `@section_partial`. Same pattern applied to Dev Lab. Path-traversal section tokens fail at routing (404).

**After Brakeman:** **Security Warnings: 0** (errors 0).

---

## 3. Dev Lab access controls

| Control | Status |
|---|---|
| Explicit opt-in `DEV_LAB_ENABLED=true` | Required |
| `Rails.env.development?` or `test` only | Required; production/staging always denied |
| Route constraint `DevLab.enabled?` | Present |
| Controller 404 when disabled | Present |
| Local interface restriction `request.local?` | **Added** → non-local → 403 |
| Auth bypass / persona impersonation | **Absent** (deferred ED2-03); page states switching is deferred |

---

## 4. Demo restoration safety

Restorer deletes **only** `demo_key IS NOT NULL` rows (memberships → entitlements → campuses → schools → organisations → users), requires `CONFIRM=yes`, then reseeds.

**Hardening:** post-delete assertions that marketing enquiry IDs and non-demo organisation/user IDs are unchanged.

**Tests:** restore preserves enquiries; restore preserves non-demo org/user; refuses without confirmation.

No cascading delete of non-demo institutional records.

---

## 5. Automated security-focused totals

**Suite run (post-fix):**

`58 runs, 209 assertions, 0 failures, 0 errors, 0 skips`

Files included: Design Studio (+ security), Dev Lab, demo seeder/restorer, institutional hierarchy, membership/authorization, tenant context isolation, authorization catalogue, platform foundation.

### Specific authorization / isolation results

| Scenario | Result |
|---|---|
| Cross-organisation access denied (context + gate) | Pass |
| Sibling-school isolation for school-scoped membership | Pass |
| Suspended membership denied | Pass |
| Revoked membership present + inactive school denial | Pass |
| Privilege escalation: unknown permission / platform without context / finance without entitlement | Pass |
| Concurrent thread Current isolation | Pass |
| Sequential Current reset (no leak) | Pass |
| DB ancestry FK blocks cross-org membership/campus | Pass |
| Dev Lab prod/staging denial + non-local 403 + no bypass UI | Pass |
| Demo restore non-demo + enquiry preservation | Pass |
| Design Studio allowlist / traversal fail-closed | Pass |

---

## 6. Remaining items (not release blockers for 02A–C acceptance)

1. bundler-audit will keep reporting GHSA-8qw7 until advisory YAML recognizes 3.x backport or project moves to 4.14+ deliberately.  
2. No production OTP/session stack yet (ED2-03) — expected.  
3. ED2-01B M1 selection defects remain open (UX, not this review’s authz defects).

---

## GO / NO-GO

**GO** for consolidated owner acceptance of ED2-02A–C.

No confirmed exploitable Design Studio template selection path remains. Dev Lab is opt-in, non-production, local-bound, without auth bypass. Demo restore cannot wipe non-demo or marketing data under tested paths. ViewComponent major upgrade is **not** required for a compatible fix on the current 3.x line.

**Do not begin ED2-02D–F until the owner accepts.**
