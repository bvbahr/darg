---
date: 2026-12-16
read_if:
  - using k x of a wheel joint as a load on a moving car
  - asserting a rolling wheel's load in newtons
refs:
  - src/sim/wheel.pmr#suspension_estimate
  - src/sim/rest_fixture.pmr#load_matches_the_momentum
---

# L-RMADK4UZQE2FMWVR On a rolling car the wheel joint's spring reads over the momentum, and the cause is not established

## Observation
The estimate k x + c rate + the wheel's weight is right at rest to about 2e-4 and over-reads when rolling: +28 % at 15 m/s with the shipped 60 Hz and four sub-steps, while the car's vertical momentum stays steady. In the 240 Hz one-sub-step control it reads +14 % at 10 m/s and agrees at 5 m/s and below. Sweeping the step and sub-steps at 15 m/s, the spring's sum over the momentum resultant reads: 60 Hz with 4 sub-steps +28 %, 60 Hz with 1 +266 %, 60 Hz with 8 +11 %, 120 Hz with 2 +34 %, 240 Hz with 1 +49 %, 240 Hz with 4 +2.2 %. With one sub-step at 240 Hz each wheel's relaxed contact impulse over h equals its static load, so the over-read is in the spring and not in the car. Hypothesis, untested: the spring is applied a second time in relax on the instantaneous velocity after positions integrate (solver.c:1283-1308, wheel_joint.c:675-694).

## Why it matters
No per-wheel newtons can be asserted from the suspension on a rolling car. Its shares between axles are checked at rest and only directionally in braking, and the quantitative braking check uses the contact reference or the whole-car resultant.
