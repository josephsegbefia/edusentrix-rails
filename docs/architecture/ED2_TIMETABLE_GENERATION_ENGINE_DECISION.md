# ED2 — Timetable generation engine decision

**Checkpoint:** ED2-07A / ED2-07B / **ED2-07B+ owner-approved hybrid direction**  
**Status:** Hybrid Ruby + optional CP-SAT architecture **approved by owner** · engine **not** implemented · stop before ED2-07C · no unapproved external service installed  
**Input contract prepared:** schema `ed2-07bp.1` (compatible with `ed2-07b.1`) via `Timetable::GenerationInputBuilder` — includes canonical school-day structure revision identifiers and normalized teaching/protected/unallocated intervals


## V1 evidence

Inspected `edusentrix-web-nextjs` Timetable sources (`src/lib/timetable/*`, models, class editor + admin APIs, `MASTER_TIMETABLE_REBOOT_SPEC.md`). Detailed file inventory: [V1 Timetable exploration](c20ea204-9eea-4bcf-be6d-437f3ee19969).

Findings:

- Primary behaviour is **manual scheduling** with validation and conflict recompute (`conflicts.ts`, `slot-write-conflicts.ts`, `validate.ts`, `publish.ts`).
- Algorithm present: deterministic **interval overlap** (sweep/pairwise), not search-based generation. Spec lists AI auto-scheduling **out of scope**.
- Hard conflicts: teacher/class overlap; room overlap at write-time; period alignment; missing references.
- Draft → publish versioning with change logs and schedule-change events; clone-from-published seeds drafts.
- Leo coach is advisory only; contact-hours are soft UI hints.
- **No production CP/SAT auto-solver** in application source. Advanced solver remains OPEN (O-11). Master UI page missing (R-26).

Therefore V2 must not “port a Next.js solver” (there is none); it should **retain** conflict/publish discipline and **add** intelligent generation as a first-class V2 capability.

## Options compared

| Approach | Validity | Speed | Scale | Explainability | Ops complexity | Rails fit |
|----------|----------|-------|-------|----------------|----------------|-----------|
| Pure Ruby backtracking + propagation | High if complete | Medium–slow | Medium schools | Strong | Low | Excellent |
| Heuristic / local search in Ruby | Medium | Fast | Good | Medium | Low | Excellent |
| Constraint programming (e.g. OR-Tools CP-SAT) via sidecar | Very high | Fast | Strong | Good with wrappers | Medium (binary/service) | Good via IPC |
| Full custom MIP | High | Variable | Strong | Weaker | High | Poor without stack |

## Recommendation (ED2-07B+) — owner approved

**Hybrid architecture:**

1. **In-process Ruby constraint layer** (already started): hard/soft registry, conflict detector, publish gates, immutable input snapshots.
2. **Canonical school day structures (Core)** supply operating windows, teaching intervals, protected activities, fixed anchors, shifts and scope resolution. Solvers must not invent day structures from period labels.
3. **Generation worker** using durable jobs + Task Centre:
   - Phase A (ED2-07C): Ruby constructive heuristic + backtracking for typical school sizes, with deterministic seeds and infeasibility reports.
   - Phase B (optional): CP-SAT sidecar when Phase A hits documented scale/quality limits — shared solver contract; independent validator; evidence-based selection.

Do **not** implement the full solver in ED2-07B+. Both engines must eventually consume identical canonical constraints from `ed2-07bp.1` (+ compatible evolutions).

## Generation contract (future)

- Immutable `input_snapshot` on `GenerationRequest` / `Version`
- Pre-validation of requirements, offerings, availability
- Background execution with progress stages (no fake %)
- Cancellation, bounded runtime, safe retry, idempotency
- Multiple candidates optional; quality scores recorded
- Hard infeasibility explained; never publish invalid grids
- Manual overrides re-validate; published versions retained on failure

## Security / deployment

- Solver (if ever added) runs offline on trusted workers; no school data egress
- Resource limits and timeouts mandatory
- No client-supplied “solved” timetables trusted without server re-validation
