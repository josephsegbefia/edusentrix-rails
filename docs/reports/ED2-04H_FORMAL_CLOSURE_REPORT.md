# ED2-04H — Formal Core Closure Report

**Date:** 2026-12-10  
**Authority:** Owner authorization for continued local development after H4 review and manual institutional/academic setup testing  
**UI posture:** Owner premium Modern Violet light UI preserved (Outfit + Source Sans 3); no redesign  
**Recommendation:** **GO for local ED2-05 Communications foundation development**  
**Not authorized:** Production release · live SMS/email/push dispatch · ED2-06 commercial packaging · Timetable / Academics product reopen · V1 changes · DB reset

---

## 1. Final Core implementation status

| Layer | Status | Evidence |
|-------|--------|----------|
| Adaptive institutional shell + owner dashboard | Closed (local) | H1 visual acceptance; H3-R adaptive nav |
| Institutional management (org/school/campus) | Closed (local) | H3 / H3-R / H4 AUD-01–03, 10 |
| Team / invitations / permissions | Closed (local) | H3 staff linking; H4 Gate `applicable_scopes` |
| Academic structure (years, levels, classes, subjects) | Closed (local) | H2 UX; H3 lifecycle; H4 drafts/scopes |
| People (students, guardians, staff) | Closed (local) | H2 UX; H4 lifecycle managers; durable CSV |
| Realtime institution sync | Closed (local) | H4 AUD-14 dual-browser evidence |
| Attachments / Active Storage UUID | Closed (local) | H4 migration + attachment security tests; post-H4 stale-cache fix |
| Solutions marketplace / entitlements (Core boundary) | Closed (local) | H3 capability matrix; Connect not required for Core |

ED2-04H is the **formal Core closure gate** after ED2-04-H1…H4. It is not a separate product rebuild.

---

## 2. H3 / H3-R / H4 closure evidence (reused)

### Automated verification

| Checkpoint | Result | Path |
|------------|--------|------|
| H4 final suite | **420 runs · 4332 assertions · 0 failures · 0 errors · 0 skips** | `ED2-04-H4_FINAL_CLOSURE_VERIFICATION.md` |
| Brakeman | **0 warnings** | `docs/acceptance/ED2-04-H4/brakeman.txt` |
| Integrity preflight | **0 conflicts** | `docs/acceptance/ED2-04-H4/integrity_preflight_final.txt` |
| AUD-01…14 | Confirmed/corrected (AUD-10 product decision retained) | `ED2-04-H4_FINDINGS_AND_DISPOSITIONS.md` |
| Attachment / draft security | Green in H4 residual closure | Final verification §4–5 |
| Active Storage UUID + school logo cast | Verified after string `record_id` + process restart; digit-prefixed UUID SQL uses full string | Runtime probe 2026-12-10 |

### Actual browser verification

| Item | Evidence |
|------|----------|
| Dual-browser realtime (AUD-14) | `docs/acceptance/ED2-04-H4/realtime/` + `evidence.json` |
| Selenium suites (students/staff/campus/academic/access) | Included in 420/4332 green suite |

### Owner-confirmed manual verification

| Scope | Confirmation |
|-------|--------------|
| H4 implementation review | Authorized continued local development |
| Institutional + academic setup | One academic year, 3 learning periods, 13 levels/classes, 12 subjects — workflows satisfactory |
| Explicit disclaimer | **Not** exhaustive manual acceptance of every feature; **not** production release authorization |

### Manual checks not yet performed (tracked, non-blocking for local ED2-05)

- Exhaustive H4 §9 manual checklist for every Core surface beyond owner-tested setup
- Hosted DEP-01B/C staging verification
- Production PostgreSQL backup / recovery / failover certification
- Live provider SMS/email dispatch
- Oakwood Education Trust governance reclassification decision
- Student promotion end-to-end (feature unavailable by design)

### Deliberately deferred product decisions

See §4 technical debt register and `DECISION_LEDGER.md`.

### Production release gates (remain NO-GO)

- Live communications providers without explicit authorization
- ViewComponent GHSA upgrade before production
- Hosted security/visual acceptance (DEP-01C)
- Backup/DR evidence (ED2-14 / ops)
- Commercial pricing / Connect packaging (ED2-06)

---

## 3. Outstanding mandatory checks executed in this closure

| Check | Result |
|-------|--------|
| Critical auth/security/data-integrity blocker scan | **None found** that block local ED2-05 |
| Academic offering semantics (312 / 156) read-only review | **No integrity defect** — see §5 |
| Communications stack inspection for ED2-05 | Completed — foundation slices started under separate ED2-05 report |
| Re-run of entire 420 suite | **Not repeated** — owner accepted reported H4 evidence; focused comms/auth/attachment smokes green in ED2-05 start |

---

## 4. Outstanding technical debt (explicitly tracked)

| Item | Disposition | Mutate data? |
|------|-------------|--------------|
| Oakwood Education Trust `independent_school` + 2 schools | **OPEN — owner decision**; access remains school-scoped (safe) | No |
| Empty Demo School legacy row | **Retain** until owner authorizes cleanup | No |
| Three orphaned Active Storage blobs | **Retain / track**; no silent purge | No |
| Student promotion policy | **OPEN / unavailable** | N/A |
| ViewComponent GHSA-8qw7-6phv-7q6p | **TRACKED** — upgrade before production | N/A |
| Child identity / Learn authentication | **OPEN (O-02)** | N/A |
| Privileged step-up authentication | **OPEN (O-02)** — verify path exists; issue path not wired | N/A |
| Account recovery | **OPEN (O-02)** | N/A |
| Ownership restructuring | **Deferred** | N/A |
| Production PostgreSQL backup / recovery / failover | **Production release gate** | N/A |

Safe restrictions preserved. Legacy data not deleted or reclassified.

---

## 5. Academic offering observations (read-only)

**Owner data (Test School Edited):** 12 subjects · 13 education levels · 13 classes · **312** active `subject_offerings` · **156** class-linked rows · **156** level-wide rows.

**Semantics**

- Assignments come from the offerings wizard with explicit grade/subject selections.
- Default **Assign to matching class groups** creates **both** a grade-level row and a class-specific row per subject × grade → `12 × 13 × 2 = 312`.
- Teaching eligibility correctly treats coverage as **level OR class** (no double requirement).
- Flash “linked N class group(s)” counts **subject×class links** (156), not 13 unique classes — accurate as coded, easy to misread.
- Grade-band directory grouping repeats the same 12 subject cards in each band the subject spans (presentation clarity issue, not duplicate catalogue data).

**Integrity defect:** **No.**

**Track before Timetable / Academics (non-blocking for Communications):**

1. Curriculum-aware grade-level recommendations  
2. Verified curriculum mappings  
3. Clear level-wide vs class-specific offering semantics in UI copy  
4. Effective offering resolution without double-counting in headlines  
5. Bulk offering modification  
6. More concise subject directory presentation  

Do **not** auto-alter the owner’s existing subject assignments.

---

## 6. Security release gates (summary)

| Gate | Local Core | Production |
|------|------------|------------|
| Server authorization + ResourceScope | Pass (H3/H4) | Retain |
| Entitlement fail-closed | Pass | Retain |
| Realtime auth + dual-client proof | Pass (local) | Hosted re-verify |
| External dispatch default OFF | Pass | Explicit activation only |
| OTP secrets out of ordinary metadata/logs | Pass | Retain |
| Active Storage UUID-safe attachments | Pass | Retain |
| ViewComponent advisory | Tracked | Must resolve |
| Backup / DR | Not certified | Must certify |

---

## 7. GO / NO-GO

| Decision | Verdict |
|----------|---------|
| Formal ED2-04 Core closure (local) | **GO** |
| Continue local development | **GO** (owner-authorized) |
| Begin **local ED2-05** communications foundation | **GO** |
| Live provider activation | **NO-GO** without explicit authorization |
| ED2-06 / Connect commercial packaging | **NO-GO** |
| Production release | **NO-GO** |

---

## 8. Related artifacts

- `docs/reports/ED2-04-H3_CONSOLIDATED_REPORT.md`
- `docs/reports/ED2-04-H3-R_FINAL_REFINEMENT_REPORT.md`
- `docs/reports/ED2-04-H4_CONSOLIDATED_REPORT.md`
- `docs/reports/ED2-04-H4_FINAL_CLOSURE_VERIFICATION.md`
- `docs/acceptance/ED2-04-H4/`
- `docs/reports/ED2-05_COMMUNICATIONS_FOUNDATION_REPORT.md` (next checkpoint)
- `docs/roadmap/DEVELOPMENT_ROADMAP.md`
- `docs/decisions/DECISION_LEDGER.md`
