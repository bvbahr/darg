---
status: accepted
date: 2026-12-16
read_if:
  - choosing the 4x4's wheel collision shape
refs:
  - src/wheel.goose#add_tyre
  - src/tests/wheel_shape_tests.goose
---

# D-LSGJGT7RDXZBPSIH Joint wheels are spheres for now

## Context
A tyre can collide as a sphere, a faceted hull, or another shape.

## Decision
Provisional: the wheel is a sphere of the tyre's radius.

## Why
Hulls lose speed and wander through their facets (74% of 15 m/s in 10 s for a 32-gon, 0.1% for a sphere), which would swamp every driving measurement.

## Consequences
A sphere has no width or flat patch, so a real tyre's contact on obstacles and kerbs is not modelled. S4 revisits it with the 4x4's wheel widths; a capsule or a cylinder pair are the candidates.
