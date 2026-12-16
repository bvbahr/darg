---
date: 2026-12-16
read_if:
  - you plan the physics workers or a physics budget
refs:
  - physics/binding_test.pmr#step
---

# L-YX6ZUXSKCVDXM2D6 Box3D's step time in the binding proof: 15 to 20 microseconds for a six-body car

## Observation
- 600 steps of the six-body car took 9.1 ms in a release pomar program and 12.2 ms in a debug one (the same -O2 Box3D archive), on a single worker. It is not a benchmark.

## Why it matters
Performance evidence, Box3D's side only: a vehicle's step is small next to a frame. The worker comparison belongs to W9.
