---
date: 2026-12-16
read_if:
  - you change the gear rule or the shift tests
refs:
  - src/sim/drivetrain.pmr#best_gear
---

# L-GAAEGC7QIHFECHU2 The drivetrain's tests: the fourth and fifth gears cross on torque below the redline, and a mutation is read before it is trusted

## Observation
Toolchain: `pomar test` takes only the project root and a full run is about 26 s, so mutation runs go in batches of mutations that do not touch the same choice (a held-ends mutation hid the redline one). A function that returns a module type must be declared on the type. Development friction: a mutation has to be read before it is trusted: a 1% shaft mutation failed on gear order and not on the tolerance it was meant to bite, so the tolerance got its own perturbation of the recorded value. Quoting a measured gain against a rounded figure hid that the real overshoot was under 0.001 rad/s. FFI: the wheel joint's spin is relative to the chassis, so the shaft speed reads the joint, not the body. Correctness: the redline decides the changes up through the third gear, but the fourth and fifth cross on torque near 5094 revs (at 530 rad/s the fourth gives 301.1 N m and the fifth 299.0), so a first-eligible-gear rule is wrong there, and the redline's own boundary is inclusive. Performance: none measured. Pomar vs Box3D: the module is pure and the world tests cover the Box3D side (the 4x4 holds gear 3 at 44.9 m/s after 14 s).

## Why it matters
The next change to the gear rule or to the wheel seam should read these before trusting a passing mutation or a rounded figure.
