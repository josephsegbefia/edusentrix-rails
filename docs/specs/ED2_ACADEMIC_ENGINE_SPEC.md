# ED2 — Academic engine specification

**Status:** Proposed · **P-ACA-001 pending owner approval** · Do not mark approved

## Evidence

V1 dual path: assessment-engine (weighted scores, rounding, boundaries, report approve/release) vs legacy gradebook/compatibility shims (R-28, BR-ACA-0004).

## Proposal P-ACA-001

Canonical V2 academics = **assessment-engine** lineage. Legacy gradebook = migration/read-only compatibility, not dual live ledgers.

## Calculation model (from verified rules)

- `final_score = Σ weighted_score` then apply `RoundingRule` (BR-ACA-0001/0002).
- Grade boundaries inclusive; pass from `is_passing` else `pass_mark` (BR-ACA-0003).
- Configurable assessment plans, grade boundaries, rounding, competency-based modes via curriculum packs — NaCCA is a pack, not global hardcode (BR-ACA-0006/0013).
- Report templates → approve → publish; released snapshots historically preserved (BR-ACA-0005).
- Corrections: governed amendment path; no silent overwrite of published history.

## Migration implications

Map V1 assessment-engine documents preferentially; quarantine legacy gradebook rows; reconcile student result samples before school cutover.

## Acceptance (post-approval)

Golden tests for weighting/rounding/boundaries; immutability of released cards; tenant isolation on results APIs.
