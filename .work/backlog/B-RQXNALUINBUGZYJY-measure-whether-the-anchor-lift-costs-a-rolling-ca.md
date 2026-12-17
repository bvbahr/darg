---
created: 2026-12-17
---

# B-RQXNALUINBUGZYJY Measure whether the anchor lift costs a rolling car its traction

## Why
Box3D clamps the friction impulse by the same pass's normal impulse (contact_solver.c, friction times totalNormalImpulse). A sub-step whose relax pass reads a zero normal impulse therefore carries no friction either. At 15 m/s on 60 Hz x 4 that is the last two of four sub-steps (L-AVTHOATPZEICXE2S). It may bear on the driven rig's slip (L-DLDEIM7MAO5ODURB) and on braking.

## Done-when
- the tangent impulse per sub-step is read with step_first (L-XA6NABPWJOD6DP7I) and set against the drive's thrust, and the slip learning says whether the lift is part of it

## Notes
From task last-impulse (U-PJKMRK3MJOXJMXHK). Untested candidate from the same task: the hub's sink grows with the roll in a step. A free sphere turning about the vertical sinks 0.08 mm at 60 Hz x 4 and 15 m/s, against 6.4 mm for a rolling one at the step's end (1.2 mm at 240 Hz x 8). The rig's corner sinks 3.3 mm at 240 Hz x 8, against 1.1 mm with the spin held at zero.
