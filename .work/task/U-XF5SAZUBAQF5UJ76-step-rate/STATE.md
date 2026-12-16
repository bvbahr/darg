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
