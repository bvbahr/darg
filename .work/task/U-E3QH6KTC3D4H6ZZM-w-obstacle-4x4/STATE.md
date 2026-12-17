---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - W11.1 to W11.3 run on the 4x4 in src/assets/classic_w_obstacle_test.pmr (W11.3 on classic_fixture::the_4x4, W11.1 and W11.2 on w_4x4) with every added and replaced gate W-ON-4X4.md's T5a brief sets, at the rates it sets
  - W11.3's outcome classifier is a pure function with the brief's table test, and the run's outcome is not none and holds every outcome bound on both runs
  - B-ZSNZBLLVKFOF54B7 is restated with the 4x4's result and the slice's comparison table under T5a is filled
  - every added or changed bound has its disproof written before measuring and a mutation that fails it, in Evidence
---

# task/w-obstacle-4x4

## Purpose
W11.1 to W11.3 on the 4x4 with DESIGN section 4's added and replaced gates, so the box car's W11 can go at T6.

## Scope
In: src/sim/obstacle_fixture.pmr (the expectation and the share as arguments, the classifier, the control), src/assets/classic_w_obstacle_test.pmr, B-ZSNZBLLVKFOF54B7, the comparison table under `#### T5a`.
Out: the box car's W11 (wheel_obstacle_test keeps "neither climbed nor stopped" until T6), any bound not in the brief.

## Context & constraints
Brief: W-ON-4X4.md, P1 to P10 and "Brief: w-obstacle-4x4 (T5a)". Records: D-M2X3COGVGUWEQ44E, D-IPOZ2AHEAOTCCSHW (the 4x4 comes from classic_fixture).


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### W11.1's control: a miss, local pending CI (P9, Q-O3)
`test_the_4x4_at_25_metres_a_second_goes_through_a_wall_of_five_centimetres_without_continuous_collision` fails in Judge mode with the sources fetched (DARG_REQUIRE_VEHICLE_SOURCES=1), debug and release: with continuous collision off the chassis' furthest reach past the far face is -0.049972534 m, not over 0.1 m (the tyres' -0.4271679 m do not pass it, as asked). The on-run (continuous on) reads -0.049901962 m. Nothing was changed after seeing it: no bound, window, run length or scenario.
- Harness checked: the car reaches 25.000013 m/s (fastest sample of the run), the chassis reaches the wall (reach past the near face 9.7e-5 m on the on-run), the window is the box car's (4 s), the wall is the box car's. The box car's same run reads +0.2646 m past the far face (baseline.txt:6826).
- Diagnosis beside it (recorded, not judged), chassis' furthest reach past the far face with continuous off: shipped rate (240 Hz in 8) -0.0189 m; 240 Hz in 4 -0.0191 m; 60 Hz in 2 sub-steps -0.0490 m; 60 Hz in 1 sub-step (0.42 m a step) -0.0485 m. No cause is claimed.
- Not yet shown in CI; the test is committed as written (red), in its own commit, for the lead to take to the owner (Q-O3: change the scenario, or drop the control).

### Disproofs, written before any 4x4 figure was measured
Each bound is the brief's (W-ON-4X4.md T5a), derived from DESIGN section 4, Goose's tolerances or the specification, not from a run:
- W11.1 control (continuous off): disproved by the chassis' furthest reach past the far face of 0.1 m or less (a sub-step at 25 m/s is 0.10 m, twice the wall), or by a tyre past the far face.
- W11.1 (continuous on): disproved by a chassis past the near face by more than 0.05 m, or any body past the far face.
- W11.2: disproved by a rear wheel not 1 m past the strip, a lean over 10 degrees, or at the shipped rate a speed share outside [0.8, 1.05].
- W11.3: disproved by outcome "neither", a precondition failing (finite, reached, a wheel bore on the step, the run's length: arrival + 0.15 v / a + STOP_WINDOW, a = r g M / M_eff), the highest speed of the last 2 s not under 0.025 m/s, a heading of 15 degrees or more, the fastest backward speed over 0.15 x 8 m/s, a roll back over (0.15 v)^2 / (2 a), a lean over 30 degrees, or (continuous on) a tyre more than 0.05 m inside.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 the step classifier and its table test pass
- 2026-12-17 W11.1 and W11.2 pass (W11.1's control is a verified local miss, committed separately); W11.3 passes on both runs
