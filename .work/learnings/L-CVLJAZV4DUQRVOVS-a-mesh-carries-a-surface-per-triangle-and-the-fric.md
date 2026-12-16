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

# L-CVLJAZV4DUQRVOVS A mesh carries a surface per triangle, and the friction callback's product gave the rule's slide within 2 % on a mesh fixture

## Observation
- Historical, on the course while it was boxes: a rotation-locked slider at 8 m/s stopped within 0.6 % of the distance the tyre friction rule predicts on each grip slab (dry, wet, loose, ice, dirt), with the surface factors as the only per-surface input. Concrete has no slab long enough to slide on, so its factor is pinned equal to dry's.
- A mesh shape selects one entry of its definition's materials per triangle (materialIndices). On a fixture mesh of two surfaces (friction 1.0 and 0.5) the callback's product gave the rule's slide within 2 % on both halves.
- The shipped test on the paved course (test_a_slider_stops_where_the_friction_rule_says_on_each_grip_surface) accepts within 10 %, the slice's criterion. The 0.6 % was not re-measured on the paved course here.

## Why it matters
The callback's product needed no per-surface tuning on boxes, and a mesh's per-triangle surfaces gave the rule within 2 % on the fixture. The 2 % is the figure to compare a measured grip against before suspecting the rule on a mesh; the 10 % is only the acceptance threshold.
