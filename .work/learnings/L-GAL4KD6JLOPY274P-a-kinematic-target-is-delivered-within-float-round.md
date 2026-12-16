---
date: 2026-12-16
read_if:
  - you move a body by a path, kinematically
  - you set a speed or turn rate on a scripted body
  - you compare a set pose or heading
refs:
  - src/sim/course_world.pmr#step
  - src/sim/target_bodies_test.pmr
  - src/sim/course_build.pmr#check_reach
  - src/sim/target_path.pmr#reach
---

# L-GAL4KD6JLOPY274P A kinematic target is delivered within float rounding, and Box3D clamps its speed and turn without a word

## Observation
- b3Body_SetTargetTransform on a kinematic body delivers it to its target pose after the step within float rounding: 1.5e-8 m and 5.5e-5 degrees over a pusher's round of a triangle (three turns in place, of 90, 135 and 135 degrees, at 1.5 degrees a step), measured at every step of 577: the round and 30 more. A body that is never to sleep needs sleep disabled: a sleeping body is left asleep by a move too slow to wake it.
- The solver clamps a body's linear speed to the world's maximum and its turn to 45 degrees a step without a word, and b3Body_SetTransform leaves a body's velocities as they were. A setting that accepts a rate a path cannot be carried at is therefore a silent lag.
- A path's average speed is not what the solver clamps. Far from the origin the f32 pose spacing (1/32768 m at 300 m) makes steps uneven: a 1.02 m/s path stepped at 1000 Hz moves 1.037 m/s in its larger steps. What the solver computes from successive poses is what has to be checked.
- b3Body_SetTransform keeps the position it is given to the bit, but the step renormalises the rotation, which moves a quaternion of f32 parts by the last bit of one part; a set heading is compared to a millionth of a degree, not with equality.

## Why it matters
A path the solver cannot carry shows only as a target that lags or trails, so the course refuses it at build, checking the displacement between the f32 poses the world is given, by the solver's own arithmetic. The same check applies to any later scripted body.
