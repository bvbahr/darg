---
date: 2026-12-17
read_if:
  - you read a wheel joint's force or load
  - you report Box3D's wheel joint bugs upstream
refs:
  - src/sim/vehicle/wheel.c3#State
  - src/sources_tests/rest_tests.c3#the_car_stands_on_its_springs
---

# L-XN23I7UYPX336U6C Box3D's wheel-joint constraint-force getter is faulty, not stale

## Observation
L-7GPZS5R3EZML2HV3 and B-XDHRCXRIXJMAFT3W say b3GetWheelJointForce looks stale. Read through C3's binding and against Box3D's source at the pin, it is wrong for another reason: it adds the lower suspension limit, a length in metres, where the solver uses the lower suspension impulse; it adds the upper impulse where the solver subtracts it; and it maps the joint's axes differently from the solver. With zero impulses and a lower limit of -0.1 m it reports a spurious 24 N. An earlier reading on this line, the force on frame A's z with the weight's magnitude, followed from the fault and was withdrawn. The getter was then unbound, so this rests on Box3D's source and that probe run, not on a test: W1, which DESIGN named to print the joint force beside the manifold sum, prints the manifold sum alone.

## Why it matters
Goose's advice holds, read a load from the contact manifolds, but the upstream report has a different bug to file: a mixed-up field and sign in the getter, not a stale cache. Anyone tempted to bind the getter again would read a force that is wrong even at rest.
