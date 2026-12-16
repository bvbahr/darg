---
date: 2026-12-16
read_if:
  - reading a wheel's load or contact force from Box3D
  - asserting dynamic wheel loads
refs:
  - src/sim/wheel.pmr#gather_contacts
  - src/sim/rest_fixture.pmr#load_matches_the_momentum
---

# L-AVTHOATPZEICXE2S A contact point's last-sub-step impulse does not read a rolling wheel's load

## Observation
A manifold point's `normal_impulse` is the last sub-step's and reads zero on a wheel rolling at speed while it carries the car. `total_normal_impulse` over the step is an estimate: with warm starting a sub-step's applied impulse is the relaxed running impulse, and the total averages the biased iterate with it. It matches the weight within 0.05 % at rest and disagrees with the whole car's momentum by 26 % on a rolling car. A point's friction impulse is likewise the last sub-step's alone, clamped by that sub-step's normal impulse, so it does not read a wheel's friction over the step either.

## Why it matters
A dynamic load bound built on it would pass or fail on the measure, not the physics. Dynamic loads are read by the measures D-VYULNJ4BUTLR2Q4U chose instead.
