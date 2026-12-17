---
phase: finalize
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
  - Five update-off controls (one test, each path after an override with the update off): the installed mass is still the override to the bit. They show preservation, not that the replay was not called: each still computes and unwraps `replayed_mass` (box3d_test.pmr, `check`), and only the final comparison is against the override rather than the prediction.
- tools/check-imports.py admits a physics test sibling on narrow rules (reviewed imports, no extern, library or C source, no symlink) and stages it in the compiler backstop; a file of a folder module named exactly `_test.pmr` is no test file (pomar needs a stem before `_test`, src/util.c is_test_name), so it is checked as the module's own. Fixtures: accepted-physics-sibling (built by the backstop; breaking the sibling makes it fail), refused-physics-sibling-foreign (extern and library), refused-physics-sibling-link, refused-physics-binding (unreviewed imports and a C source in siblings), refused-physics-folder-test-stem (a `_test.pmr` whose off-list extern must be refused as the module's, not as a test file's). Disproof for the stem rule: were `_test.pmr` taken for a test file, the fixture's output would be the test-file refusal instead; weakening `>` to `>=` in `is_test_file` did make `test-check-imports` fail on it, with that output, and the change was reverted. The same rule holds in `module_of` (a `src/sim/_test.pmr` is a module of the simulation, not a skipped test file): fixture refused-sim-test-stem has it import a `*_fixture` module, which only a test may. Disproof written first: were the file taken for a test file, the check would print nothing; putting `stem.endswith("_test")` back in `module_of` made `test-check-imports` fail on that fixture with empty output, and the fix was restored. (A first draft importing a non-sim module could not tell the two apart, since the lexical reading refuses that either way; it was dropped.)
- Temporary mutations of the replay against the moved tests (`--run replay_predicted`, the ten prediction comparisons), each reverted. What would disprove each claim, written before running: dropping the Steiner shift moves the tensor by a large amount, so it must fail all ten; the mass times 1.0000002 moves every mass by 1-3 ulp, so it must fail all ten; the centre as `weighted / mass` is at most one ulp and may be invisible on some paths, so it must fail at least one. Results: Steiner shift dropped, 10 of 10 failed (e.g. hull inertia xx predicted 243.1, installed 482.0; the capsule paths because the binding refused the shape); mass times 1.0000002, 10 of 10 failed; centre by division, 2 of 10 failed (the two ordinary-capsule tests), 8 passed because those paths round alike. The last shows the comparison can fail, not that every one-ulp change is caught.
- `mise run box3d-test`: 103 passed (92 before). The one full `mise run test` run before the move had 954 passed and 1 failed: `test_the_4x4_holds_every_gate_at_the_shipped_rate` timed out at 10 s with the host's load average near 110, and it passed alone on rerun.
- astra review: round 1 not ready, round 2 ready after fixes; the lead checked the fixes (423d0ac) and the same stem rule carried into module_of (1fe7175)
- merged as #105 (ee3314e): local gate check ok, test 1005 passed 0 failed; CI run 49986602404 green in 15m56s

## Harvest
- [x] decision → D-GAV56FW7GCVFGKDM: a physics module may have a test sibling that brings nothing foreign (reviewed imports, no extern, library or C source, no symlink), so a test reads the binding's private names without a public one (L-7PLFZZXXJPJN5KR3 updated)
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
- 2026-12-17 phase execute → finalize
