---
date: 2026-12-16
read_if:
  - moving a kinematic body along a scripted path
  - a kinematic body lags the pose it is drawn at
refs:
  - src/target.goose#pose_at
  - src/tests/sim_tests.goose
---

# L-7LIDQMWPVVIQYZOF Box3D caps a kinematic body's turn per step

## Observation
Box3D clamps a body's rotation to B3_MAX_ROTATION (pi/4) per step unless allow_fast_rotation is set, kinematic bodies included: a target turned a half turn in one step was left 2.36 rad off its drawn pose. Within the cap, set_target_transform turns by the sine of half the angle integrated to first order, so a pi/8 step falls about 0.003 rad short; the next step aims at the path again, so it does not add up.

## Why it matters
A scripted path with instant turns draws a body where it does not collide. Turning at half the cap keeps f32 rounding clear of it.
