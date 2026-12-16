---
date: 2026-12-16
read_if:
  - you judge W12
  - you tune the springs against a bank
refs:
  - src/sim/tilt_fixture.pmr
---

# L-7TWBBJTV5CJ3N33Q The tilt table tips at 0.895 of the static angle on the box car and 0.902 on the Goose spec

## Observation
The static tipping angle atan(half track / centre height) is 49.21 deg (Goose 49.54). The car tips at 44.06 deg (Goose 44.69), found by bisection to 1 deg. At 30 deg the lean is 2.28 deg and the drift over the whole run 0.0116 m.

## Why it matters
The bound is the share of the static angle in [0.8, 1.0] with half a degree of slack, so the car passes. The shortfall is probably the springs' lean and the tyres' flattening; that is a hypothesis, not tested.
