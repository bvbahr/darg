---
date: 2026-12-16
read_if:
  - you change the stage's arenas or what it builds
refs:
  - src/stage/stage.pmr#kept_bytes
  - src/stage/stage.pmr#build_bytes
---

# L-U2E4HUR6KOO5TLSK The stage's arenas sit at 84 and 88 percent of what their byte formulas ask for, which is the formulas' slack

## Observation
Measured with the real 4x4 on the real course, the stage's kept arena is used to 84 percent and its meshes arena to 88 percent of kept_bytes and build_bytes.

## Why it matters
The formulas scale with the vehicle and the course, so the 84 and 88 percent are the formulas' own slack, not a margin a heavier load eats: a heavier load fails at the cap only through a formula that undercounts it. Two loads held to the formulas in tests, the real one and a made heavier one, make that less likely without ruling it out; D-E6FINCXVTIV2VRQN gives the program room over the formulas.
