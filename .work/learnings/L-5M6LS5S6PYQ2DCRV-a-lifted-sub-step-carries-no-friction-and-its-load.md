---
date: 2026-12-17
read_if:
  - reading or bounding a wheel's friction or traction per sub-step
  - a driven wheel's push seems short at speed
refs:
  - physics/wheel_contact_test.pmr#test_wheel_contact_traction
  - physics/wheel_contact_test.pmr#check_traction
---

# L-5M6LS5S6PYQ2DCRV A lifted sub-step carries no friction, and its load moves to the loaded ones

## Observation
Box3D applies friction in the relax pass only, clamped at mu times that pass's normal impulse. A sub-step in which a turning wheel's anchor lifts (L-AVTHOATPZEICXE2S) therefore carries no friction, and the next sub-step warm-starts from none. The load is not lost, though. The loaded sub-steps' normal impulses sum to the weight's: 68.87 against 68.96 N s at 60 Hz x 4 and 15 m/s.

On the sampled drive-cap steps (3 m/s², 15 m/s) the corner loses no push to the lift. Each step's push is within 1 % of the geometry's ideal for that step's own lever. The shares at 15 and 1 m/s agree within 1 % at 60x4 and at 240x8. The raw pushes differ by about 3 %, because the deeper sink shortens the lever. What the lift does change is headroom: the loaded sub-steps use 0.57 (60x4) and 0.72 (240x8) of mu N, against 0.40 when nothing lifts.

## Why it matters
At the drive's cap, lift is not a traction loss, so a push or speed claim need not correct for it. It does bring the grip limit nearer: a wheel that lifts reaches mu N in its loaded sub-steps sooner than an unlifted one would. This is not a traction-limit result. That is B-V3LMI4OZGROKNHU3, and a finer step or more torque may change it.
