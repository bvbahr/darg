---
date: 2026-12-16
read_if:
  - you set a body's mass data or add shapes after
  - a mass test of many shapes misses by a fraction of a gram
refs:
  - src/sim/vehicle/chassis.c3
---

# L-B4TYF3IZQBIIL2FZ Box3D weighs a body in floats and takes its reach when mass data is set

## Observation
- Box3D sums a body's shape masses in floats, so 742 hulls weigh the 1580.6 kg chassis 0.0017 kg off (1.1e-6 of it, past the golden's 0.001 kg), where the same masses summed in doubles are 4e-12 off. The centre (4.3e-7 m from the box-mass centroid the test sums itself, which is 0.0634 m from skelly's centre) and inertia (moved to the golden's centre) (6.4e-7 of an entry) stay inside the golden's tolerances. A mass test of many shapes holds the float sum to the tolerance plus a float share (2e-6 of the mass) and the doubles to the tolerance alone.
- `b3Body_GetShapes` lists a body's shapes newest first, and a new body is static, so a chassis body needs a dynamic type for its shape masses to count. Box3D's default shape def asks for the mass update and weighs 1000 kg/m^3.
- `b3Body_SetMassData` takes the body's min and max extents from the shapes it holds at that moment, and a shape added with the update off does not refresh them. Mass set before the shapes leaves a zero reach that sleep and continuous collision use. The mass figures read back the same either way, a chassis turning at 1 rad/s in zero gravity with sleep on is awake in the right order and asleep in the reverse, and Box3D's dirty-mass mark is only asserted, so nothing in Release shows it.
- The stowed spare wheel's bounds are the same under a half-turn about the slot's up and under a swap of the two axes it is symmetric about, so only a turn that moves its axle shows in its boxes.

## Why it matters
A mass test that reads back figures cannot tell the right order of calls from the wrong one, and a bounds test cannot tell every wrong spare rotation; each needs the check named here.
