---
date: 2026-12-16
read_if:
  - choosing the 4x4's wheel collision shape
  - a car loses speed or wanders for no clear reason
refs:
  - src/tests/wheel_shape_tests.goose
  - src/wheel.goose#add_tyre
---

# L-4PMAVJAW3V3UP36J Wheel shape decides rolling loss and torque following

## Observation
On a 15 degree slope a free-rolling hull wheel keeps 74% (32 sides), 62% (16) or 40% (8) of a sphere's distance; from 15 m/s on the flat a 32-gon loses 74% of its speed in 10 s and a 16-gon 99%, a sphere 0.1%. Under drive torque a 32-gon reaches 16.2 of 25.5 m/s predicted at 9 s and wanders 7.5 degrees; spheres follow to 3%. On a sphere the tyre material's rolling_resistance acts as a clean drag knob: 0.015 gives 1.004 of 0.015 g, so skelly's value carries over.

## Why it matters
Facets act as large rolling resistance and steering noise, so the wheel shape is a driving-model decision, not a rendering one. A sphere has no flat patch and no width, so obstacle and contact behaviour of a real tyre width is untested with it.
