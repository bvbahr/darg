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
Held for the lead: W11.1's control on the 4x4 misses locally (Q-O3); the owner chooses to change its scenario or drop it. Everything else is done and committed; no merge, push or PR.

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

### Mutations
Each patch and log is in /scratch/agent1/darg/U-E3QH6KTC3D4H6ZZM/mut/ (NAME.patch, NAME.log; scratch, not durable), run with the defect applied after every precondition and the source restored with `git checkout -- src`. Figures are the 4x4's, 60 Hz / 4; "both" is the on-run and the off-run. Filters: `wall`/`strip`/`ends_as_an_outcome_on_a_step`/`step_classifier`.
- A-nan (last sample's velocity NaN): the finiteness check fails in W11.1, W11.2 (both) and W11.3 (both).
- B-wall-far (wall at z = 220): "the car reaches the wall" fails, reach -118.1 m past the near face.
- C-near-face (near face read 0.11 m nearer): the near-face check fails, 0.110098 against 0.05.
- D-far-face (far face reference moved 100 m nearer, to `WALL_AT - 100`): chassis +99.975 and tyres +99.598 both fail.
- E, F (the control's own assertion, miss): E (on-run with continuous off, chassis -0.04997) and F (control with continuous on, chassis -0.0499) cannot be shown: the control is already red (Q-O3), so a mutation cannot show its chassis check failing for the intended reason. G (the far-face reference moved 100 m nearer, to WALL_AT - 100, in the control, so the reach reads 100 m more) passes the chassis check (+99.975) and fails the tyres check (+99.598): the tyres assertion is live.
- H-strip-far-edge (far edge +100 m): both rear checks fail, -36.5 m at 60/4, -22.4 m at the shipped rate.
- I-strip-cut-short (run 0.5 s): both rear checks fail, -8.79 m and -8.75 m.
- J-strip-lean (lean against AXIS_Z): lean 89.99 and 89.998 degrees fail the 10 degree ceiling.
- K-strip-share (denominator x2): share 0.49298 at the shipped rate fails [0.8, 1.05].
- L-step-reached (face read 100 m on): "the car reached the step" fails on both runs (furthest -99.41, -99.40); "a wheel bore on the step" unaffected.
- M-step-touched (a second slab 50 m aside as the obstacle): "a wheel bore on the step" fails on both runs; "reached" unaffected.
- N-classifier-near-face (dropped `hub.z > WALL_AT`): the table row "fronts lifted short of the near face" classifies hung, wanted arrested.
- O-classifier-low-end (`>= ARREST_BACK`): the -0.5 row classifies arrested, wanted rebounded.
- P-classifier-high-end (dropped `< ARREST_FORWARD`): the +0.3 row classifies arrested, wanted neither.
- Q-classifier-rebound-needs-none-on-top (rebound moved outside the none-on-top block): "one front on top, the rest short, the front 3 m short" classifies rebounded, wanted neither.
- R-outcome-neither (two changes: the step's top read 100 m higher, so no wheel is on top, and the face reference moved 100 m nearer, to WALL_AT - 100, so the front reads about 98 m past it): outcome neither on both runs (front +98.00 and +98.25), "the outcome is climbed, hung, arrested or rebounded" fails on both.
- S-at-rest-first-window (window read from the run's first seconds): "at rest" fails on both runs, highest speed 8.001 and 8.0009 m/s against 0.025.
- T-heading-from-right-axis: heading 92.21 and 94.01 degrees fail the 15 degree bound on both runs.
- U-thrown-back-sign (`+velocity.z`): fastest backward speed 8.0 against [-100, 1.2] fails on both.
- V-rolled-back-from-start (rolled back measured from the start z): 18.52 and 18.50 m against 5.047 fails on both.
- W-step-lean (lean against AXIS_Z): 89.995 and 89.999 degrees fail the 30 degree bound on both.
- X-sink (depth with 1.5 R): on-run 0.1942 m fails [0, 0.05]; the off-run's 0.270 is recorded and passes, as it is never judged.
- Y-length-precondition (STEP_SECONDS 8): "the run lasts as long as the car needs" fails on both (12.745 s needed); "at rest" fails too, the car still moving.
No bound was changed after a figure was seen.

### Arenas (P7)
Peaks read through `arena.usage().peak`, the same under `mise run test` and `--release`: the wall, strip and control drives 128,008 B at 60/4, the strip at the shipped rate 502,408 B, the step 440,008 B, the 4x4's load 107,428,784 B. The fixture's 16 MB run arena and 32 MB step arena do not fail and were not resized; classic_w_obstacle_test's load arena is 128 MB, 25 % over its measured load peak.

### Review round 1 (astra)
- The step's two bounds divide by the rolling deceleration, which the box car lacks (resistance 0): they are read only under `Expectation.Specified` (`meet_a_step`'s `specified` argument in obstacle_fixture.pmr); the box car's W11.3 figures are identical to the baseline.
- Mutation Z (`<` to `<=` on ARREST_FORWARD; patch and log in mut/Z-classifier-forward-inclusive.*): the new row "none on top, the front exactly 0.1 m past the face" classifies arrested, wanted neither, and the table test fails. Derivation: the arrested window is the open interval (ARREST_BACK, ARREST_FORWARD), so a front exactly at +0.1 is Neither; no row tested that boundary before.
- The comments at the top of obstacle_fixture.pmr and above `stops_at_a_wall` state the hypothesis, not the result: the 4x4's control measures otherwise.
- The tests are renamed so that no name contains another (strip at 60 Hz: `..._at_sixty_hertz`; step on: `..._with_continuous_collision`), so each is timed alone below.

### Timing (P3, information)
Each passing 4x4 test run alone: invocation wall time, less the compile total `--time` reports, less the start-up of a filter matching nothing (0.16 s in debug and release), each by a filter that matched exactly one test (the tests are named so that no name contains another; each passing test's line in the raw files shows "1 passed"; the files also hold two zero-match calibration rows and the failing control). The raw lines are in /scratch/agent1/darg/U-E3QH6KTC3D4H6ZZM/timing-debug.txt and timing-release.txt (scratch, not durable). Information, no bound. The control (a miss) is excluded from the reported timings.
- debug, seconds: wall on 0.96; strip at 60 Hz 0.88; strip at the shipped rate 1.05; strip off 0.87; step on 1.27; step off 1.29; classifier table 0.00.
- release, seconds: wall on 0.50; strip at 60 Hz 0.49; strip at the shipped rate 0.67; strip off 0.48; step on 0.65; step off 0.65; classifier table 0.00.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: W11.3's outcome is a pure classifier over a pose (hubs and front), so its table test needs no simulation; refs src/sim/obstacle_fixture.pmr#classify
- [ ] backlog: W11.1's control on the 4x4 misses at 60 Hz in 4 sub-steps: the chassis does not pass the far face with continuous collision off (-0.05 m against more than 0.1 m), where the box car passes it by 0.26 m; the owner decides to change the scenario or drop the control (Q-O3)
- [ ] learning: five dimensions: a gate's pass depends on the vehicle, the rate, the sub-steps, continuous on or off, and the scenario; a control that discriminates for one vehicle can fail to for another, so each is measured per vehicle and per rate before it is judged
- [ ] process: the mutation helper must carry the `--run` filter from the first use, or the first mutation runs the whole suite

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 the step classifier and its table test pass
- 2026-12-17 W11.1 and W11.2 pass (W11.1's control is a verified local miss, committed separately); W11.3 passes on both runs
