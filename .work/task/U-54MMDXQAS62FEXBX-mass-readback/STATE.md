---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a test-only read-back compares mass, centre and inertia to the prediction for each shape kind, without widening the binding's public API
---

# task/mass-readback

## Purpose
Each attach path's installed mass data is checked against the replay's prediction

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-F4Q3XPNMJDRRUDTG Read back Box3D's installed mass data bitwise against the replay's prediction for every attach path

### Why
The replay returns only yes or no, so a test cannot check its prediction against what Box3D installs for hull, sphere, capsule and mesh attaches with the update on; a wrong prediction that happens to accept is unseen (L-TZDGHK2MIBRSVCAG).

### Done-when
- a test-only read-back compares mass, centre and inertia to the prediction for each shape kind, without widening the binding's public API

### Notes
TODO


## Next
Review of the coder's work, then finalize: the one owner judgment is whether `replayed_mass` may stay public (see Harvest).

## Evidence
- physics/mass_readback_test.pmr: 11 tests, each path (hull, sphere, capsule, capsule within the slop of a point, mesh) with the mass update on from a computed mass and after an override, and with the update off after an override. mass, centre and the nine inertia entries are compared by bit pattern to `replayed_mass`, and every one matched: no mismatch to report.
- `mise run box3d-test`: 103 passed (92 before).
- Each comparison fails when the prediction is wrong, shown by temporary mutations of the replay, reverted: dropping the Steiner shift of `shifted_into` failed 10 of 11 (the capsule was refused by the binding itself); the centre as `weighted / mass` for `weighted * (1 / mass)` failed the capsule paths only, the other paths rounding alike; the returned mass times 1.0000002 failed all 10 that compare to the prediction.

## Harvest
- [ ] decision: the replay's result is public as `replayed_mass`, the one widening of the binding, because a test module cannot see private names and the binding may have no test sibling (tools/check-imports.py); the alternative is letting check-imports admit a physics test sibling that holds no C and no extern
- [ ] learning: a one-ulp change to the replay's centre (division for the product with the reciprocal) is caught on the capsule paths only, so bitwise equality there needs several shapes and densities to see rounding
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 the replay returns its mass data (`replayed_mass`), and a test module reads it back against Box3D's installed mass for every attach path
