---
date: 2026-12-16
read_if:
  - you assert a cornering limit over a window
  - you read the box car's lateral force
refs:
  - src/sim/turn_fixture.pmr#slides_at_the_limit
---

# L-DDWTEEDXTAJI3HDS The box car builds its sideways force over the first 1.5 s of a fast corner: 0.61 of mu N, not the limit

## Observation
The box car at 12 m/s with steer 0.5 reaches 0.614 of mu times the normal impulses sideways over the first 1.5 s, 0.75 over the next 1.5 s and 0.44 over the next (whole-car momentum, `car::resultant`). No window of six steps used more than 0.89 of mu N. The sideways force builds as the front slip angle grows (the test `test_a_fast_corner_slides_with_the_tyres_friction_and_no_more` prints the build-up and the slip angles). DESIGN's bound [0.8, 1.05] over the first 1.5 s is not met and DESIGN gives no reason for it; the test pins the miss.

## Why it matters
The wheel-joint tyre does not give a corner its friction limit at once, so a cornering fixture that asks for the limit over a fixed window reads the build-up, not the limit. Whether that is the tyre model or the joint's compliance was not tested.
