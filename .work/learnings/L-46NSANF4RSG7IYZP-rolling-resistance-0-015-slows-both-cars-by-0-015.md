---
date: 2026-12-16
read_if:
  - you set a tyre's rolling resistance
refs:
  - src/sim/shape_fixture.pmr#resists_by_the_spec
---

# L-46NSANF4RSG7IYZP Rolling resistance 0.015 slows both cars by 0.015 g within 1 %

## Observation
The coast's deceleration is 0.994 of 0.015 times the run's own gravity on the box car and on Goose (bound 0.7 to 1.3).

## Why it matters
The spec's coefficient is the one the solver applies; no scaling is needed.
