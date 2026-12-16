---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - the corner is chosen from the scene's own sky or horizon, or a retuning that moves it fails with the reason stated in the tuning's own test
  - The PR into pomar is merged after an astra review, with a learning on the five dimensions
---

# task/orbit-smoke-corner

## Purpose
The orbit smoke's sky check holds when the orbit camera is retuned or scenery stands behind the showcase, or fails naming the tuning, not a test assumption.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-2GOSRM6PNZ6K6DDA Make the orbit smoke's corner check robust to retuning and scenery

### Why
The smoke's top-left corner is sky only for the shipped orbit opening, so retuning content/orbit_camera.json or putting scenery behind the showcase can fail it (D-S4BGFJIQWUYDF4B5); it names the corner, but the cause is then a test assumption.

### Done-when
- the corner is chosen from the scene's own sky or horizon, or a retuning that moves it fails with the reason stated in the tuning's own test

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Green CI on its PR into pomar, then merge.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- test_gl_the_orbit_view_draws_the_showcased_vehicle: tools/check clean, tools/pomar test src 800 passed 0 failed, tools/smoke 6 passed 0 failed (orbit test ok). Mutation 1: sky expectation shifted by 9 in red: FAIL 'the frame shows no sky'. Mutation 2: orbit_camera.json pitch_deg -80 (view wholly on ground): FAIL with the same message. Both reverted.
- Criterion 1: the sky pixel is now found in the frame itself, so a retuning that leaves any sky in view passes; one that shows none fails, naming the tuning among the causes. astra reviewed it (one Medium, one Low, both fixed in 293b4a0, checked by the lead); the five-dimension learning is L-XLW7BDRAJ2E5ORZ2.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: toolchain/correctness - a check that names a pixel couples to the tuning; asking whether any pixel is the scene's sky colour keeps the tested claim (the sky colour is visible) without the position. It does not prove a complete or upright readback; src/render/screen_gl_test.pmr checks orientation. Process: git checkout of a file to undo a mutation also undoes the uncommitted real edit; commit first, mutate after.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 review fixes: comments narrowed, message widened, D-S4BGFJIQWUYDF4B5 consequence edited in place
- 2026-12-16 phase execute → finalize
