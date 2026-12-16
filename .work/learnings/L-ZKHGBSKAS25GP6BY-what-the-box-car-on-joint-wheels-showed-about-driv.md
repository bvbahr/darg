---
date: 2026-12-16
read_if:
  - tuning cornering, slides or steering
  - sizing the 4x4's suspension travel
  - measuring lateral acceleration in a test
refs:
  - src/tests/steering_tests.goose
  - src/tests/grip_tests.goose
  - src/tests/bump_tests.goose
  - src/tests/motion.goose#mean_acceleration
  - src/carspec.goose#steering_angles
---

# L-ZKHGBSKAS25GP6BY What the box car on joint wheels showed about driving

## Observation
- At its friction limit the car slides at -20 degrees side-slip and loses 8.4 of 12 m/s in 4.5 s: with Coulomb friction a slide is a heavy brake.
- Ackermann against parallel steering moves a gentle corner's curvature by under 7 points of the bicycle model's; with a half command the car is within 1.2% of the bicycle's curvature at 5 m/s and corners at 0.64 of its acceleration at 6.5 m/s. Whether it understeers progressively with load is not established.
- Independent 2 Hz corner springs on a rigid chassis leave the lightest wheel 0.10 of its static load with two diagonal wheels lifted 0.08 m (static theory 0.36), and none at 0.15 m.
- skelly's steering lock is 0.5 rad on the centreline wheel; Ackermann makes the inner wheel 33.0 degrees.
- Lateral acceleration has to come from per-step changes of world velocity, split into along- and across-travel parts; yaw rate times speed holds only in a steady side-slip and overstated both slides here.

## Why it matters
Carrying speed through a slide needs a slip-angle curve (S5a), not friction alone. The 4x4's solid axles articulate to 0.4 m, so its travel must not be sized from the box car's corners. Tests that measure grip with the wrong acceleration pass on the wrong numbers.
