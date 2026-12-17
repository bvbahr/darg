---
date: 2026-12-17
read_if:
  - you compare a corner's curvature with the bicycle model
refs:
  - src/sources_tests/steering_tests.c3#the_car_turns_the_kinematic_corner
---

# L-72ESYVBJNE5OYXOX The 1.2 % bicycle-curvature figure of the Goose driving learning is not reproduced, even by Goose's own current run

## Observation
L-ZKHGBSKAS25GP6BY says the box car with a half command is within 1.2 % of the bicycle model's curvature at 5 m/s. W5.2 on the C3 box car reads 1.0503 of it, 5.03 % over. Goose's own scenario, run on this host at its tests' revision with nothing changed, reads 5.06 % over (0.111925 against 0.106531), 0.03 points from C3's. So the 1.2 % is a historical figure that the Goose scenario itself no longer reproduces; the C3 line agrees with Goose's current run, not with the learning.

## Why it matters
W5.2's gate is 8 %, so neither figure fails it, but a reader who takes 1.2 % as the expected curvature error would chase a fault that does not exist. Compare against a current run of the reference, not a learning's figure.
