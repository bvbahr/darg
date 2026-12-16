---
date: 2026-12-16
read_if:
  - you write a helper two test files need, or a test of what main does per frame
refs:
  - src/assets/game_fixture.pmr#Game
  - src/drive/pilot.pmr#frame
---

# L-Y32ERBPCC6PYUFVL Test helpers are not shared between test files, and a frame's logic is testable once it leaves the program's loop

## Observation
Five dimensions. Toolchain and development friction: a test file's helpers are not visible to another, and the one time they seemed to be the coupling was accidental, so a helper two test files need lives in a pub fixture module (assets/game_fixture). Frame logic taken out of main into src/drive/pilot is testable with no devices or clock, which is where the review's placement and press bugs were found. Correctness: an interpolation test passed with the chassis unblended because the car barely moved between steps, so assert each body moved first; a view's test must assert which view it got, not only what it selected. FFI: no change. Performance: the rig derives in 21 KB, held by a 32 KB arena. Separating pomar from Box3D: no change; the rig clones what it keeps so the load arena can be freed.

## Why it matters
Each of these cost a review round or a wrong pass; the first two shape where the next test goes.
