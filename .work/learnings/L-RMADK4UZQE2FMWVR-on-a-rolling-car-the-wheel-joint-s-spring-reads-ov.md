---
date: 2026-12-17
read_if:
  - using k x of a wheel joint as a load on a moving car
  - asserting a rolling wheel's load in newtons
  - reasoning about Box3D's soft spring across solve and relax
refs:
  - src/sim/wheel.pmr#suspension_estimate
  - src/sim/rest_fixture.pmr#load_matches_the_momentum
  - physics/wheel_contact_test.pmr
---

# L-RMADK4UZQE2FMWVR On a rolling car the wheel joint's spring over-reads, because the solve pass reads a speed the travel does not show

## Observation
The estimate k x + c rate + the wheel's weight is right at rest, to about 2e-4. It over-reads on a rolling wheel. As the car reads it, the over-read is +11.2 % at 60 Hz with 8 sub-steps and +0.45 % at the shipped 240 Hz with 8. It falls with the number of sub-steps, not with the step rate alone.

The cause is the solve pass, not a second application of the spring in relax. The hypothesis of 2026-12-16 is refuted. The relax pass reads exactly the rate of the travel, and a locked wheel has both applications and no over-read.

On a turning wheel, the previous sub-step's relax contact pass changes the wheel's speed, because the contact anchor lifts (L-AVTHOATPZEICXE2S). The next solve pass's spring damper, weighted by s², then reads a speed made of the relative speed plus the spring's and the contact's warm starts, which the travel does not show. So the mean spring impulse falls short of k x h, and the car settles deeper. At 60x4 and 15 m/s the travel is 80.9 mm against a 62.1 mm sag.

`physics/wheel_contact_test.pmr` reproduces every sub-step to rounding from Box3D's soft-constraint coefficients and the order of its passes. Two controls separate the cause from friction on these rigs:
- a frictionless wheel coasting at its launch spin over-reads the same;
- a held wheel, with or without friction, does not.

## Why it matters
At the shipped rate the over-read is inside DESIGN's 2 %. At coarser settings, no per-wheel newtons can be asserted from the suspension on a rolling car, so a check uses the contact reference or the whole-car resultant. What the estimate should do for a rolling wheel is open in the backlog. This stops being true if Box3D changes its pass order, or how its spring reads speed.

A claim about an effect that depends on the wheel's spin needs a locked-wheel control. The hypothesis refuted here stood through a whole sweep without one.
