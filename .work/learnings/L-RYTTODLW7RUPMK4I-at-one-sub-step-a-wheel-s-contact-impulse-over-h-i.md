---
date: 2026-12-16
read_if:
  - judging a wheel's load or the front share under braking
  - reading manifold normal_impulse as a load
refs:
  - src/sim/scenario_fixture.pmr#reference_load
  - src/sim/brake_fixture.pmr#reference_of
---

# L-RYTTODLW7RUPMK4I At one sub-step a wheel's contact impulse over h is its load, a fixture reference that does not generalise to the shipped sub-step count

## Observation
With the world at one sub-step (240 Hz) each wheel's contact `normal_impulse / h` is its load: at 15 m/s the four sum to the momentum resultant (16549.58 N against 16549.58 N). Braking from 15 m/s, the front axle's share of that load matches Mah/L within the stated terms (spin, pitch, relative motion, vertical momentum, the weight's lever h / L per step, the centre's place, rounding): W3.2 0.00244 within 0.00678, W3.3 0.00192 within 0.00490. At the shipped sub-step count the manifold keeps the last sub-step's impulse, which is zero on a rolling wheel, so the reading does not carry over.

## Why it matters
It is the quantitative check on load transfer; `scenario_fixture::reference_load` refuses any other sub-step count. Nothing of the car reads it.
