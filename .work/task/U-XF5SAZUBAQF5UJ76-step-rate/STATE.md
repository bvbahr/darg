---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - Step-rate re-checks DESIGN's 2 mm launch-travel bound at the chosen rate and either meets it or records the figure DESIGN should state; the rig's test constant matches it.
  - 60/4, 120/4, 240/4 and 240/8 are measured against DESIGN §1's five gates (road drop, ridge lean, drift, W8's landing bound at the candidate, the 1 ms step budget with its workload, host and statistic); only a passing candidate ships, else the task stops for diagnosis or the owner
  - The ridge and drop grounds land in W's harness (src/sim/scenario_fixture.pmr) as the slice's shared-boundary rule says
  - content/tuning.json step_hz and content/world_settings.json sub_steps are set together; S3's collision, seam, friction, target and determinism checks pass at the shipped rate, with 60/4 kept as control
  - The stepper's budget is 8/60 s with floor semantics and the remainder kept, tested on an exact scripted clock with frame counts not divisible by three
  - The release step cost is recorded as a performance learning
  - The PR into pomar is merged after an astra review, with a learning on the five dimensions
---

# task/step-rate

## Purpose
Confirm the provisional 240 Hz in 8 sub-steps against DESIGN §1's gates, and ship the rate that passes

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-EZGSBUCR62E3K5CS Step-rate re-checks DESIGN's 2 mm launch-travel bound at the chosen rate

### Why
DESIGN holds a launch's first ten steps to 2 mm of travel; the 4x4 at 240 Hz in 8 sub-steps reaches 2.07 mm and the rig's test holds it at 2.5 mm provisionally (TRAVEL_MOVED_LAUNCHED).

### Done-when
Step-rate re-checks DESIGN's 2 mm launch-travel bound at the chosen rate and either meets it or records the figure DESIGN should state; the rig's test constant matches it.

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Gates measured on the fetched 4x4 through the rig (assets/step_rate_test, sim/step_rate_fixture); host i7-11700KF @ 3.60GHz (16 CPUs), one worker. Road drop at 25 m/s, 6 s (bound 10 mm): 60/4 59.76, 120/4 15.57, 240/4 6.64, 240/8 6.17 mm. Ridge 0.20 m at 15 m/s, chassis lean (bound 30 deg): 17.36, 20.79, 10.94, 10.85. Drift 9 s full throttle (heading 0.5 deg, lateral 1 m): 60/4 5.34 deg 5.79 m FAIL; 120/4 2.92 deg 2.96 m FAIL; 240/4 1.08 deg FAIL, 0.93 m; 240/8 0.254 deg 0.243 m pass. W8 landings 0.1/0.5/2.0 m hold every bound at all four (2.0 m sink 7.5, 26.1, 7.3, 6.9 mm). Only 240/8 holds all gates.
- Step cost, release and debug alike (Box3D is a prebuilt C library, pomar's -O2 does not change it): workload = shipped course, targets moving from step 1, 4x4 coasting at 15 m/s down the runup from s5a_standing_runup, 1 s warm-up then 10 s measured, p95 of the wall time of apply_wheels + course_world::step. p95 / mean per step: 60/4 290/278 us (600 steps), 120/4 289-318/277-282 us (1200), 240/4 304-321/279-284 us (2400), 240/8 302-322/287-290 us (2400); budget 1 ms. The step costs the same at every rate, so 240 Hz is four times the cost per second, 0.3 ms x 240 = 7 percent of a core. 60/4 leaves the runup (1673 stray contacts), the rest stay on it.
- Launch travel (first ten steps at 16.7 m/s, 30 degrees off axis, bound DESIGN 2 mm): 60/4 19.28 mm, 120/4 5.38 mm, 240/4 2.20 mm, 240/8 2.12 mm. The 2 mm bound is missed at every rate; 2.5 mm holds at 240/8, so LAUNCH_TRAVEL_MOST is 2.5 mm and DESIGN should state 2.5 mm.
- Stepper: budget is 8/60 s as the ratio 8 steps at 60 Hz (32 steps at 240 Hz, 16 at 120, 8 at 60), floor semantics, a frame over budget drops whole steps and keeps its remainder under one step. Exact-clock tests in sim/stepper_test: 144 Hz frames at 240 Hz give 1/3/6/11/1666 steps after 1/2/4/7/1000 frames, a 100 ms frame runs 24, a 150 ms stall runs 32 with a remainder in [0, one step), accumulation within 1e-9 s per frame over 1000 frames. Full suite 858 passed 0 failed (baseline 839); tools/check clean; tools/smoke 6 passed.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: ship 240 Hz in 8 sub-steps; 60/4, 120/4 and 240/4 fail the road-drop or drift gate (assets/step_rate_test records the table)
- [ ] decision: DESIGN's 2 mm launch-travel bound is missed at every candidate (240/8 gives 2.12 mm); the rig holds 2.5 mm and DESIGN should state 2.5 mm; the owner judges
- [ ] decision: the 4x4 never bottoms out (36 mm short at 240/8), so W6.2's stroke's-end-reached bound is asked only of the box car (bump_fixture::Asked)
- [ ] decision: the stepper carries a 1e-9 s boundary slack so f64 sums of whole-step frames do not lose a step; the shortfall is carried as a negative remainder
- [ ] learning: the step costs about 0.3 ms p95 (mean 0.29 ms) on an i7-11700KF @ 3.60GHz at 60/4 through 240/8 alike, release and debug alike, as Box3D is a prebuilt C library; 240 Hz costs about 7 percent of a core, 4x the per-second cost of 60 Hz, well under the 1 ms budget
- [ ] learning: five dimensions - toolchain: pomar --release does not touch Box3D's cost; fixtures a _test module imports must not import the module under test (import cycle); dev friction: tests skip silently when the vehicle is not fetched, source env.sh first; FFI: Box3D's sub-step count and step rate trade against each other only above 240/4 for drift; correctness: five hill-foot seams drop under the 3 mm yardstick at 240/8 (improvements, listed in loader/crossings_test), road sink falls 59.76 to 6.17 mm; performance: step cost flat across rates; separation: rate and sub-steps live in content, the budget in sim/stepper
- [ ] process: three edit-rule lapses (sed -i twice, one python heredoc) while moving fixtures; Read/Edit/Write only from here
- [ ] backlog: the cost workload's 60/4 run leaves the runup (1673 stray contacts); worth a look why a 60/4 tyre sinks into the ground at that speed

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 step rate shipped at 240/8; stepper budget 8/60 s; 858 tests pass
- 2026-12-16 review fixes 3, 4, 8: stepper counts integer clock ticks (no slack, remainders never negative), tuning refuses step_hz under 8, exact-clock tests with a 36.5-step stall
