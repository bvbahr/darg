---
date: 2026-12-17
read_if:
  - changing the wheel's shape or the chassis' fittings
  - changing a wheel joint's collide_connected
refs:
  - src/sim/wheel.pmr
  - src/assets/classic_overlap_test.pmr
---

# L-ECPY5J4JC3H3C3G5 In the shipped 4x4 only the wheel joint's collide_connected keeps the wheels off the chassis

## Observation
The tyre and rim boxes never reach Box3D: the wheel's shape is a sphere of 0.375 m, which is into six to eight chassis fittings at rest and into the chassis at every probed pose. The wheel joint's collide_connected false is all that stands between the wheels and the chassis, and it holds at the stops, at rest and at both ends of the lock. Related: D-VRTCDD5O35MVZPRB, D-LLHROFU57NHCBAB3.

## Why it matters
Turning collide_connected on, or giving the wheel a body its joint does not connect, would make every wheel collide with the chassis at rest. It stops being true when the wheel's shape or the chassis' fittings change.
