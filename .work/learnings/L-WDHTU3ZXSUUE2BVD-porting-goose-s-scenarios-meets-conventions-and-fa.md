---
date: 2026-12-17
read_if:
  - you port a Goose scenario or test to C3
  - you move the W scenarios onto the 4x4
refs:
  - src/scenario/fixture.c3#Fixture.commands
  - src/scenario/tilt.c3#first_over
  - src/scenario/motion.c3#contiguous
  - src/sources_tests/steering_tests.c3#a_partial_steer_scales_the_lock_tangent
---

# L-WDHTU3ZXSUUE2BVD Porting Goose's scenarios meets conventions and faults to flip or fix, not copy

## Observation
Porting Goose's scenarios to C3 met conventions and faults that a port must flip or fix rather than copy:
- The golden's wheels come right before left on each axle (wheel 0 is the front right), and a steer is positive to the right on this line where Goose's is positive to the left, so a Goose script ported to commands negates every steer. W5 turns left with a negative steer, so every signed reading keeps Goose's sign, and a test asserts the wheels' sides.
- Goose's rig scales the lock's tangent by the steer, not the angle; scaling the angle is 6.5 % less at half a command, and review caught it.
- Goose's tilt table marks "no angle over" with 0 and tests for 0 to take the first, so a car over at a bank of 0 is overwritten by the next angle over and passes. W12 returns the first index or a distinct none.
- A float acos reads a chassis tilt under about 0.02 degrees as exactly zero, so a lean of 0 means no more than that; pitch and roll read through asin keep small angles.
- A run's trace has to be checked whole (every time finite, each sample one step after the last, the run's exact length) before a reading takes its last sample; a final timestamp alone let a short or gapped trace pass a gate.

## Why it matters
Each passes silently when copied: a sign that cancels in a magnitude, a sentinel that hides a failure, a trace that ends at the right time with the wrong samples. S4 ports the same scenarios to the 4x4 and meets them again.
