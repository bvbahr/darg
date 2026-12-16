---
date: 2026-12-16
read_if:
  - installing a friction rule in a world, writing a callback Box3D calls, or changing Box3D's worker count
refs:
  - src/physics/friction.c3
---

# L-ZCWUYC5763RTFJCH Box3D mixes friction through a world callback that C3 can supply and Box3D runs on its worker threads

## Observation
At Box3D f555ee42 friction mixing is a world callback, `b3FrictionCallback` (`float (float frictionA, uint64_t materialA, float frictionB, uint64_t materialB)`), set in `b3WorldDef.frictionCallback` or with `b3World_SetFrictionCallback`; with none, Box3D mixes by the square root of the product. Tests (`src/tests/physics_friction_tests.c3`) slide a box of friction 0.8 on a ground of 0.5: it loses speed by mu g with mu 0.63 by default and 0.4 with darg's C3 product rule installed by either route, so the solver calls the C3 function. With four workers and a pile of 400 boxes the rule ran on 4 distinct threads in each of 10 runs, so Box3D calls it from its worker threads as well as from the stepping thread; a C3 function with no temp allocator, no thread-local and no global state, as `product_friction` is, is safe there.

## Why it matters
W installs `physics::product_friction` in every world it creates (D-G56RCNKVLOCELJNC); a world that skips it mixes by the square root and a vehicle grips differently, with no error. A callback that allocates, logs or reads an application global would race on those threads, so the rule stays a pure function of its four arguments.
