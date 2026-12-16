---
date: 2026-12-16
read_if:
  - you change the stage's arenas or what it builds
refs:
  - src/stage/stage.pmr#kept_bytes
  - src/stage/stage.pmr#build_bytes
---

# L-U2E4HUR6KOO5TLSK The stage's arenas sit at 84 and 88 percent of what their byte formulas ask for

## Observation
Measured with the real 4x4 on the real course, the stage's kept arena is used to 84 percent and its meshes arena to 88 percent of kept_bytes and build_bytes.

## Why it matters
An arena refuses at its cap and does not grow, so a heavier vehicle or course would fail there; astra judged the present margins fine.
