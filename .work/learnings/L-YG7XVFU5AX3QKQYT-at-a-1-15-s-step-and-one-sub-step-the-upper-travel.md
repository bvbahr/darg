---
date: 2026-12-16
read_if:
  - you pick a step rate or sub-step count
  - you judge W9 cells
refs:
  - src/sim/stability_fixture.pmr
---

# L-YG7XVFU5AX3QKQYT At a 1/15 s step and one sub-step the upper travel passes its stop by 0.135 m

## Observation
In W9's 12 s script the box car's upper travel at 1/15 s with one sub-step is 0.1347 m past its limit (Goose 0.105 m); every other cell stays within 0.1 m. The same cell's lower stop is 0.0724, pitch at the end 0.264 deg, roll 0.439 deg. The result is the solver's coarse-step behaviour as the review found it, not a widened bound.

## Why it matters
The test keeps the 0.1 m bound and expects that one cell to fail; it fails if the cell starts to pass or any other cell fails. See the backlog item for the remedy.
