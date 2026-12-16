---
date: 2026-12-16
read_if:
  - building mesh shapes through goose_physics
  - measuring distance or clearance to a mesh
  - physics::check aborts far from the cause
refs:
  - src/course_world.goose#region_body
  - src/course_load.goose
  - src/tests/course_world_tests.goose
---

# L-6JJLEMEGT4QHZDLX goose_physics limits met building the proving ground

## Observation
- `closest_point(body, …)` skips mesh shapes (returns 3.4e38) and `closest_point(shape, …)` crashes on a mesh shape; clearance to a mesh can be measured by growing a ball with `overlap_shape`.
- A mesh shape takes at most 255 materials; past that the binding records a misuse that is sticky, so `physics::check` aborts later, far from the cause. `is_valid(Shape)` tells at once.

## Why it matters
Both fail away from the call that caused them. The first is worth reporting upstream (B-XDHRCXRIXJMAFT3W).
