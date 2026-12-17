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
Review of the coder's round-1 fixes, then finalize.

## Evidence
- physics/box3d_test.pmr, the binding's test sibling (the private `replayed_mass` and `raw_compute_*_mass` are read there; the binding's public API is unchanged): 11 tests over five attach paths (hull, sphere, capsule, capsule within the slop of a point, mesh).
  - Ten prediction comparisons: each path with the mass update on, from a computed mass and after an override. Mass, centre and the nine inertia entries are compared by bit pattern to `replayed_mass`, and every one matched: no mismatch to report.
  - Five update-off controls (one test, each path after an override with the update off): the installed mass is still the override to the bit. They show preservation, not that the replay was not called, and consult no prediction.
- tools/check-imports.py admits a physics test sibling on narrow rules (reviewed imports, no extern, library or C source, no symlink) and stages it in the compiler backstop; fixtures: accepted-physics-sibling (built by the backstop; breaking the sibling makes it fail), refused-physics-sibling-foreign (extern and library), refused-physics-sibling-link, and refused-physics-binding (unreviewed imports and a C source in siblings).
- Temporary mutations of the replay, reverted, with the tests in their first home (the module the tests lived in changed, the arithmetic and the tests did not): dropping the Steiner shift of `shifted_into` failed 10 of 11 (in the capsule tests the binding itself refused the shape); the returned mass times 1.0000002 failed all ten prediction comparisons. The centre as `weighted / mass` for `weighted * (1 / mass)` was caught by the two ordinary-capsule tests only, the other paths rounding alike: this shows the comparison can fail, not that every one-ulp change is caught.
- `mise run box3d-test`: 103 passed (92 before). The one full `mise run test` run before the move had 954 passed and 1 failed: `test_the_4x4_holds_every_gate_at_the_shipped_rate` timed out at 10 s with the host's load average near 110, and it passed alone on rerun.

## Harvest
- [ ] decision: a physics module may have a test sibling that brings nothing foreign (reviewed imports, no extern, library or C source, no symlink), so a test reads the binding's private names without a public one (L-7PLFZZXXJPJN5KR3 updated)
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 the replay returns its mass data (`replayed_mass`), and a test reads it back against Box3D's installed mass for every attach path
- 2026-12-17 round 1: `replayed_mass` private again, the tests moved into the box3d_test.pmr sibling that check-imports now admits
