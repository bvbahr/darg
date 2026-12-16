---
date: 2026-12-16
read_if:
  - you write a helper two test files need, or a test of what main does per frame
refs:
  - src/assets/game_fixture.pmr#Game
  - src/drive/pilot.pmr#frame
  - src/main_test.pmr
  - src/sim/rig.pmr#DERIVE_BYTES
---

# L-Y32ERBPCC6PYUFVL Test helpers are not shared between test files, and a frame's logic is testable once it leaves the program's loop

## Observation
Five dimensions.
- Toolchain and development friction: a test file's helpers are not visible to another test file, and the one time they seemed to be was accidental coupling; a helper two test files share is a fixture of its own. Frame logic that leaves the program's loop is testable without devices or a clock, and that is where the review's placement and press bugs surfaced.
- Correctness: a test can pass for the wrong reason when its precondition does not hold (a car that barely moved hides a missing blend; a view substituted for another hides that view's checks), so a test asserts its precondition before what it measures.
- FFI: no change.
- Performance: the rig's derivation stays well inside its arena.
- Separating pomar from Box3D: no change; owning what the rig keeps is what lets the load arena go.

## Why it matters
Each of these cost a review round or a wrong pass; the first two shape where the next test goes.
