---
date: 2026-12-16
read_if:
  - you judge W11's step
  - you change continuous collision or the wheel's contact against a step
refs:
  - src/sim/obstacle_fixture.pmr#meet_a_step
---

# L-EXZBBRIBBKAELEOF The box car, with continuous collision on, runs onto a 0.25 m step, rolls back off it and neither climbs nor stops

## Observation
At 8.0 m/s, 6 mm off the centre line, the box car's chassis front gets 2.86 m past the step's face, then the car rolls back to 1.61 m before the face and still moves at 0.90 m/s after 14 s. No sample has all four wheels bearing on the step. The Goose spec does the same (front -1.92 m, 0.89 m/s). With continuous collision on, the tyres sink 33.7 mm into the step on the box car, 6.6 mm on Goose. With it off the car climbs, sinking 82.9 mm and 82.5 mm.

## Why it matters
DESIGN's "climbed or stopped" is met by neither outcome, so the test expects the failure and fails when the car begins to climb or stop. Whether a car should climb such a step is the owner's call. The cause is not established.
