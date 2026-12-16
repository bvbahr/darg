---
date: 2026-12-16
read_if:
  - taking a ride height or a settled baseline
  - comparing a wheel's height on a box against a mesh
refs:
  - src/loader/world_files_test.pmr#test_a_wheel_rolls_over_every_shipped_seam_within_three_millimetres
---

# L-SJEBDN3QFM4VTTGN A wheel settles 5 mm lower on a Box3D box than on a mesh triangle at one top

## Observation
A wheel-sized sphere at rest settles at 0.3888 m on a Box3D box and at 0.3939 m on a mesh triangle whose top is the same height: 5.1 mm apart, about Box3D's linear slop.

## Why it matters
A baseline or a ride height measured on one kind of shape does not hold on the other, so a seam check compares heights taken on the same kind of shape, and a figure carried between them is off by the slop.
