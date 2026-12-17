---
date: 2026-12-17
read_if:
  - choosing the 4x4's wheel collision shape
  - a car loses speed or wanders for no clear reason
refs:
  - src/sources_tests/wheel_shape_tests.c3#a_sphere_rolls_free_and_steers
  - src/sources_tests/wheel_shape_tests.c3#the_rolling_resistance_is_a_clean_drag_on_a_sphere
  - src/sources_tests/rest_tests.c3#the_free_wheels_roll_down_a_slope
---

# L-YQN2FO75MEMOFLG6 Wheel shape decides rolling loss on the C3 box car as on Goose's

## Observation
Each claim of L-4PMAVJAW3V3UP36J that W carries, tested through C3's binding on the box car (hulls a prism of the export's 0.1875 m tyre width on the tyre's radius):
- From 15 m/s on the flat in 10 s a sphere loses 0.125 % of its speed, a 32-gon 72.7 % and a 16-gon 99.6 % (Goose 0.1, 74 and 99): confirmed.
- On a 15 degree slope a free-rolling 32-gon keeps 0.748 of the sphere's distance (Goose 74 %): confirmed by W1.4.
- Hulls make steering noise: a standstill steering error of 3.4 to 3.5 degrees on a hull against 0.001 on a sphere, and a coast wandering 3.4 to 10.4 degrees against 0.13.
- Material rolling resistance is a clean drag on a sphere: 0.015 slows the coast at 1.0027 of 0.015 g (Goose 1.004), 1.040 of the figure with the wheels' spin as inertia. On a 32-gon it adds 0.108 m/s^2 to the facets' 1.090, so drag and facets do not add.
- Not tested here: the 16- and 8-gon on the slope, and the 32-gon under drive torque.
- A vertical-acceleration gate was isolated from the speed gate by a small bump and not a large one: a 0.02 m ridge across the coast fails the ride's RMS alone, a 0.05 m ridge fails the speed share first.

## Why it matters
The sphere's choice (D-LSGJGT7RDXZBPSIH) holds on this line, and skelly's rolling resistance carries over as a drag knob on a sphere only. S4's choice of a wheel shape for the 4x4 starts from these figures.
