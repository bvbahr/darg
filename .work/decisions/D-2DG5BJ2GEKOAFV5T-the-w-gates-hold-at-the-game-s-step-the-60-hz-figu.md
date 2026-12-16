---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - adding or changing a W scenario or its gate
  - a W gate fails at 60 Hz
refs:
  - src/tests/scenario.goose#the_games
  - src/tests/drive_tests.goose
  - src/tests/brake_tests.goose
  - src/tests/bump_tests.goose
  - src/tests/obstacle_tests.goose
  - src/tests/grip_tests.goose
---

# D-2DG5BJ2GEKOAFV5T The W gates hold at the game's step; the 60 Hz figures stay as measurements

## Context
The W scenarios were written for the box car at 60 Hz with 4 sub-steps. Skelly's 4x4 on the same scenarios fails seven of them at 60 Hz, each from the step rather than the car: drift from its off-centre mass (W2.1), the lighter rear wheel locking under a full pedal (W3.2), lean over a fast ridge (W6), speed lost over a ridge and a strip (W6.1, W11.2), the non-continuous wall control (W11.1) and a rebound off a step (W11.3). The owner ruled on each on sheet s4-feel, taking astra's recommendation.

## Decision
The W gates hold at the game's step (1/240 s in 8 sub-steps, D-WLIIH7NBQGAYV46D); the 60 Hz figures stay as measurements beside them.
- W2.1 drift, W3.2's rear lag, W6's lean and W11.2's speed after are gated at the game's step.
- W3.2's lag is asserted at a pedal under the grip (0.8) at both rates; a full pedal asserts the measured behaviour wheel by wheel: the lighter rear locks, the others roll.
- W6.1 compares the speed as the car leaves the ridge with the same car coasting as far on flat ground, a measured control.
- W11.1's non-continuous control asserts the chassis passes the wall (more than 0.1 m), the tyres not.
- W11.3 accepts a bounded rebound: reverse speed at most 0.15 of the approach, at rest facing forward, rolled back no further than such a rebound coasts.
- W7's grip patch is 0.35 in both scenarios.

## Why
The game is what the owner drives, so a gate on feel holds where the game runs; the 60 Hz figure shows how far the step alone moves it, so it stays visible rather than gated. A gate the car cannot meet for a reason that is not a fault would be loosened case by case otherwise.

## Consequences
- A new W scenario names its rate; a gate on driving feel runs at scenario::the_games().
- Changing the step means re-measuring every W gate.
- Each revised gate was shown to fail under a mutation when it was revised (S4).
