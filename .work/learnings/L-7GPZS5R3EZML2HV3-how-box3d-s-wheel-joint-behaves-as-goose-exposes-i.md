---
date: 2026-12-16
read_if:
  - building or tuning a wheel joint
  - reading wheel load, spin or joint error
  - an unsteered wheel's torque looks doubled
refs:
  - src/wheel.goose#joint_def
  - src/wheel.goose#read
  - src/suspension.goose
  - src/tests/wheel_axis_tests.goose
  - src/tests/wheel_motor_tests.goose
---

# L-7GPZS5R3EZML2HV3 How Box3D's wheel joint behaves as Goose exposes it

## Observation
Measured on the W box car at the physics pin:
- Suspension runs along frame A's x, spin is about frame B's z, steering about A's x. Goose's WheelJointDef comment (a's z, b's x) is wrong.
- Suspension hertz acts on the joint's reduced mass (about the wheel's), so a body frequency needs that conversion; with it the car stands on the spring theory's sag and rings at 1.87 Hz, damping 0.69, for 2 Hz and 0.7 asked.
- Without allow_fast_rotation a wheel's spin clamps at a quarter turn per step (17.7 m/s for a 0.375 m wheel at 60 Hz).
- b3GetWheelJointForce looks stale; the sum of contact-manifold normal impulses over the sub-step reproduces the car's weight exactly. The joint's linear separation includes the suspension's own travel, so the hub's distance off the joint line is the error measure.
- The spin impulse is warm-started twice when steering is off, so an unsteered wheel at its motor limit gives 1.98 times its torque. Enabling steering on every wheel with a zero limit on the unsteered ones gives 1.000, and loaded rear wheels stay within 0.07 degrees.
- Spin runs ahead of the road by about 9% at 60 Hz and 50 rad/s (1.5% at 240 Hz) without changing the force on the car.
- A shape's friction can change under a car: the next step's contacts use the new value.
- ManifoldPoint.total_normal_impulse counts the relax pass as well as the sub-steps, so over the step it is about twice the weight a resting car puts on the ground: it tells whether a contact pressed at all in the step, but is no force.
- wheel::read's normal force is the last sub-step's impulse, so a rolling wheel can read 0 while grounded (separation < 0) when only earlier sub-steps pushed; contact is read from `grounded`.

## Why it matters
Each of these silently gives wrong numbers rather than an error: a misread axis, a spring off by the mass ratio, a top speed capped by the solver, a load read from a stale force, a doubled drive torque. The 4x4 (S4) builds on the same joint.
