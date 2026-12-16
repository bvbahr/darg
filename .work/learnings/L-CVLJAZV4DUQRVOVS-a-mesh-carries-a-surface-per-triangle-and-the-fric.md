---
date: 2026-12-16
read_if:
  - you give ground a grip by surface
  - you change the friction callback or the surface factors
refs:
  - src/loader/world_files_test.pmr#test_a_slider_stops_where_the_friction_rule_says_on_each_grip_surface
  - src/sim/physics_world.pmr#mix_friction
  - src/sim/course_build.pmr#surface_of
---

# L-CVLJAZV4DUQRVOVS A mesh carries a surface per triangle, and the friction callback's product stops a slider within 0.6 % of the rule

## Observation
- A rotation-locked slider at 8 m/s stops within 0.6 % of the distance the tyre friction rule predicts on every grip slab of the course (dry, wet, loose, ice, dirt), with the surface factors as the only per-surface input. Concrete has no slab long enough to slide on, so its factor is pinned equal to dry's.
- A mesh shape selects one entry of its definition's materials per triangle (materialIndices), and the friction callback's product gave the rule's slide within 2 % on both halves of a two-surface mesh, against 0.6 % on boxes.

## Why it matters
The rule needs no per-surface tuning and the paved regions lose no grip authoring by being meshes. The 2 % on a mesh is the figure to compare a measured grip against before suspecting the rule.
