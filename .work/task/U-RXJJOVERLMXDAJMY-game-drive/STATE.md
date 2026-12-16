---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - the rig is derived from the loaded assembly before the vehicle arena is freed, or the free moves past it
  - the pack arena stays freed right after the load, which the assembly survives by test
  - The car in the course's world; the stand-in retired; chassis parts and wheels drawn at interpolated poses, steered and spinning; the orbit view about the driven car
  - Opens in Chase; views and driving as DESIGN §2; reset as DESIGN §1
  - 'game_test: the real course and car under scripted commands, wheel transforms interpolated; the framebuffer check replacing the showcase''s; -start, -handbrake'
  - astra's review passes and the five-dimension learning is recorded
---

# task/game-drive

## Purpose
The program drives the 4x4 on the course (S4 wave 2): the car in the course's world, chassis and wheels drawn at interpolated poses, opening in Chase, driven and reset as the slice's DESIGN §1 and §2 say

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-35XHUQF5BZS4SHNT Derive the rig from the loaded assembly before main frees the vehicle arena

### Why
main.play frees the vehicle arena after the stage uploads; the assembly lives in it, so a rig derived later would read freed memory.

### Done-when
- the rig is derived from the loaded assembly before the vehicle arena is freed, or the free moves past it
- the pack arena stays freed right after the load, which the assembly survives by test

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- the rig keeps nothing of the vehicle arena (clones the chassis boxes, engine curve, gearbox ratios, fittings); classic_rig_test test_the_rig_outlives_the_arena_the_vehicle_was_loaded_into frees and overwrites the arena, fails with the curve left a view
- the program drives the 4x4: sim/driven_car holds the car launched at a start of the course, stepped by a command, recovered or launched again, its bodies' poses of the last two steps blended by alpha; stage draws chassis parts at the chassis pose and each wheel's parts at its wheel body's pose (origin at the hub); the stand-in, sim/world, stage/shapes and the tuning and scene stand_in/showcase are gone; scene.json names the vehicle and the first start (drive); -view defaults to chase, -start and -handbrake are flags
- tools/pomar test src: 905 passed, 0 failed; tools/smoke ok (incl. -start s5a_cruise_60 -handbrake 1); test_gl_the_chase_view_draws_the_driven_car: the car differs from the empty frame in 5.4% of the pixels, bounded 2% to 15%

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 main: rig derived into its own arena beside the vehicle load, car built in play before the vehicle arena is freed
- 2026-12-16 re-pointed two decision refs (D-S4BGFJIQWUYDF4B5, D-OJ6RMIL4FR37LSSA) at the renamed stage/vehicle_look.pmr and the chase framebuffer test; their text is untouched
