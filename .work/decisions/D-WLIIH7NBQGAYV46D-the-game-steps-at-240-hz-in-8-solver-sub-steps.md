---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - choosing or changing the step rate or the solver's sub-steps
  - a W figure moves with the step
refs:
  - src/sim.goose#SUB_STEPS
  - content/tuning.json
  - src/tests/scenario.goose#the_games
---

# D-WLIIH7NBQGAYV46D The game steps at 240 Hz in 8 solver sub-steps

## Context
At 60 Hz the 4x4 rides 0.107 m sunk into the ground at 25 m/s (a tyre turning far within one step sinks), is pitched 38.7 degrees by a 15 m/s ridge, and full throttle veers it 4.9 degrees in 9 s. The W slice's defaults were 60 Hz with 4 sub-steps (L-FPJ7IBNPAAUNB2AN).

## Decision
The game steps at 240 Hz (content/tuning.json step_hz) in 8 solver sub-steps (sim::SUB_STEPS). Tests reach that step through scenario::the_games().

## Why
At 1/240 s the sink is 0.0055 m, the ridge leans the car 8.8 degrees and the veer is 0.22 degrees; 4 sub-steps leave the veer at 0.96. The step costs about 0.25 ms with all 742 chassis boxes, well inside a frame.

## Consequences
- A change to the step rate or the sub-steps moves the W figures; the W gates the coarse step alone fails are held at this step (D-2DG5BJ2GEKOAFV5T).
- The drawn pose is interpolated between steps as before; nothing outside the simulation depends on the rate.
