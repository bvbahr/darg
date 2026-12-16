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

# D-2DG5BJ2GEKOAFV5T Each W gate names the rate it holds at; the gates the coarse step alone fails hold at the game's step

## Context
The W scenarios were written for the box car at 60 Hz with 4 sub-steps. Skelly's 4x4 failed seven of their original gates. Some failures come of the coarse step and vanish at the game's step (1/240 s in 8 sub-steps, D-WLIIH7NBQGAYV46D): W2.1's drift, W6's lean over the fast ridge and W11.2's speed after the strip. Others fail at both rates and are the car's: the lighter rear wheel locks under the full pedal (W3.2), the speed share after the small ridge is 0.42 / 0.43 (W6.1), and the step throws the car back rather than holding it (W11.3). W11.1's non-continuous control fails its 0.5 m ceiling at 60 Hz (1.195 m) and shows no tunnelling at all at the game's step. The owner ruled on each on sheet s4-feel, taking astra's recommendation.

## Decision
Each gate names the rate it holds at, and the rate it is only measured at:
- W2.1 drift: gated at the game's step (0.5 degrees, 1 m); 60 Hz and the centred control measured.
- W3.2 lag: gated at both rates at a pedal under the grip (0.8 of skelly's), 0.2 at 60 Hz and 0.1 at the game's step. The full pedal is gated at both rates on what it does: the lighter rear locks, the other three roll.
- W6 lean: gated at the game's step (30 degrees) for the 15 m/s ridge and at 60 Hz for the small ridge and 6 m/s; the 15 m/s ridge at 60 Hz is measured. The structural checks hold at every rate run.
- W6.1 speed after the small ridge: gated at 60 Hz (0.6 to 1.0) as the speed when both rear tyres clear the ridge over the same car's speed coasting as far on flat ground; the game's step is measured.
- W11.1 wall at 60 Hz: with continuous collision, gated as before. Without it, the control asserts the chassis passes the far face by more than 0.1 m and the tyres do not.
- W11.2 strip: gated at the game's step (0.8 to 1.05); 60 Hz measured.
- W11.3 step at 60 Hz, continuous collision on and off: the car climbs, hangs, stands within 0.5 m, or rebounds within bounds. On every path it is thrown back at no more than 0.15 of its approach speed and settles at rest facing the way it came; a rebound rolls back no further than such a rebound coasts under rolling drag.
- W7 grip patch: 0.35 in both scenarios.

## Why
The game is what the owner drives, so a gate the coarse step alone fails holds where the game runs, and the 60 Hz figure stays visible as a measurement of the step. Where the car itself fails the original criterion at both rates, the gate asserts what the car does, bounded, so a change in that behaviour still fails a test instead of the gate being loosened case by case.

## Consequences
- A new W scenario names its rate; a gate on driving feel that the coarse step alone fails runs at scenario::the_games().
- Changing the step means re-measuring every W gate.
- The lighter rear's lock and the rebound off the step are the car's and asserted as measured rather than hidden by a gate; whether skelly's own model locks that wheel too is backlog (B-M2ZORRAUOBJSWMKJ, the rear brake balance).
