---
status: accepted
date: 2026-12-16
read_if:
  - changing the squat or braking theory bounds
refs:
  - src/sim/theory_fixture.pmr#squat
  - src/sim/theory_fixture.pmr#rear_lock_deceleration
---

# D-SXW2OFVCDNC5KF5E Whole-car theory for squat and rear-lock deceleration

## Context
W2's squat and W3's rear-lock deceleration need a theory value to bound against.

## Decision
Both use the whole car's mass, centre height and wheelbase (M h / L), as W's DESIGN states. The road torque the rear tyre must hold is taken after the wheel's rotational inertia.

## Why
It is the theory DESIGN names, and per-axle shortcuts hid the inertia term that the thin rear margin makes matter.

## Consequences
The bounds move with the spec. A change to the car's mass distribution changes them without a hand edit.
