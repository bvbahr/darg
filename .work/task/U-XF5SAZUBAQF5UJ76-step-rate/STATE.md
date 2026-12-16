---
phase: finalize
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
- Gates measured on the fetched 4x4 through the rig (assets/step_rate_test, sim/step_rate_fixture); host i7-11700KF @ 3.60GHz (16 CPUs), one worker. Physics gates run at zero rolling resistance (DESIGN section 1; production 0.015 only for launch, cost), whole coast measured. Road drop at 25 m/s, 6 s (bound 10 mm): 60/4 65.93, 120/4 16.00, 240/4 6.74, 240/8 6.27 mm. Ridge 0.20 m at 15 m/s, chassis lean (bound 30 deg): 17.19, 21.95, 11.25, 10.86. Stroke's end past, ridge (W's bound -5 mm to +30 mm at 60/4): 60/4 +31.7 mm, 120/4 -53.2, 240/4 -35.3, 240/8 -36.0. Drift 9 s full throttle (heading 0.5 deg, lateral 1 m): 60/4 5.84 deg 6.22 m FAIL; 120/4 3.00 deg 3.29 m FAIL; 240/4 1.16 deg 1.06 m FAIL; 240/8 0.265 deg 0.270 m pass. W8 2.0 m sink at 0.0075/0.026/0.0073/0.0069 m; the owner (2026-12-16) bounded the shipped rate's sink at 50 mm at every drop, the 2 m one included, and the injected-landing test fails a sink just over the bound from 0.1, 0.5 and 2 m. Only 240/8 holds all gates. W6.2's bound on the stroke's end is W's (5 mm short to the 30 mm give) and the 4x4 does NOT meet it at 60/4: travel goes 31.7 mm past, 1.7 mm over the give. The owner (2026-12-16) kept that miss as a tracked exception pinned in (30, 35] mm (known_to_miss plus a cap; mutations at -36, +30, +31.7, +36 mm pass only at +31.7), a return inside 30 mm calling for a review. At 240/8 the shipped check judges the structure, at most 30 mm overshoot (it is 36 mm short) and the 30 deg lean, with no attainment asked, as the owner confirmed. Measured, not explained: the 4x4 reaches its stroke's end at 60/4 and falls short at 120/4, 240/4 and 240/8; that the finer step is the cause is a hypothesis. W1.1 rest penetration at zero resistance on the single ground, front far/near, rear far/near, at both 60/4 and 240/8: 60/4 1.071/1.138/1.049/1.117 mm, 240/8 1.071/1.139/1.049/1.117 mm (within 0.0003 mm); the hub, frame, sag and lean bounds hold at both too; every wheel misses the 1 mm first written; the owner (2026-12-16) set the limit at 1.25 mm for both rates, and all eight figures hold it. Scripted clock: 144 Hz frames are exact ticks (3, 6, 144 frames give 5, 10, 240 steps).
- Step cost, release and debug alike (Box3D is a prebuilt C library, pomar's -O2 does not change it): workload = shipped course, targets moving from step 1, 4x4 coasting at 15 m/s down the runup from s5a_standing_runup, 1 s warm-up then 10 s measured, p95 of the wall time of apply_wheels + course_world::step. p95 / mean per step: 120/4 409/384 us (1200 steps), 240/4 427/400 us (2400), 240/8 419/392 us (2400); budget 1 ms (valid workloads only). 60/4 is an INVALID workload (the car leaves the runup: 1673 stray contacts), so no 60/4 cost is claimed and no flat-across-rates claim is made. The cost gate reads the p95, not the mean.
- Launch travel (first ten steps at 16.7 m/s, 30 degrees off axis, DESIGN first said 2 mm): 60/4 19.28 mm, 120/4 5.38 mm, 240/4 2.20 mm, 240/8 2.12 mm, from the one shared single-ground fixture. The owner (2026-12-16) set the moving launch at up to 2.5 mm, inclusive, in the rig's test and the gate alike; the standing start stays 2 mm. DESIGN states it.
- Stepper: budget is 8/60 s as the ratio 8 steps at 60 Hz (32 steps at 240 Hz, 16 at 120, 8 at 60), floor semantics, a frame over budget drops whole steps and keeps its remainder under one step. Exact-clock tests in sim/stepper_test: 144 Hz frames at 240 Hz give 1/3/6/11/1666 steps after 1/2/4/7/1000 frames, a 100 ms frame runs 24, a 150 ms stall runs 32 with a remainder in [0, one step), accumulation within 1e-9 s per frame over 1000 frames. Final run after the third review: full suite 880 passed 0 failed (baseline 839); tools/check clean; tools/smoke passes.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: ship 240 Hz in 8 sub-steps; 60/4, 120/4 and 240/4 fail the road-drop or drift gate (assets/step_rate_test records the table)
- [x] decision: the owner's bounds for the 4x4 (2026-12-16): a moving launch changes no wheel's travel by more than 2.5 mm in ten steps (DESIGN's 2 mm was missed at every candidate; 240/8 gives 2.12 mm), rest penetration at most 1.25 mm at both rates, the shipped rate's tyre sink at most 50 mm at every drop including 2 m, the shipped ridge judged on structure, 30 mm overshoot and 30 degrees of lean without the stop being reached, and the 60/4 ridge's +31.7 mm a tracked exception pinned in (30, 35] mm
- [x] decision: W6.2's bound on the stroke's end stays W's and is not loosened (a decision the owner confirmed, 2026-12-16; folded into the bounds decision above)
- [x] decision: the stepper counts whole clock ticks in an integer accumulator (no slack, remainders never negative); step_hz under 8 is refused by tuning as its budget would be zero
- [x] learning: the step costs about 0.42 ms p95 (mean 0.39 ms) on an i7-11700KF @ 3.60GHz at 120/4 through 240/8, release and debug alike, as Box3D is a prebuilt C library; 240 Hz is about 10 percent of a core, well under the 1 ms budget; a workload is valid only if the car stays on the runup (60/4 does not)
- [x] learning: five dimensions - toolchain: pomar --release does not touch Box3D's cost; fixtures a _test module imports must not import the module under test (import cycle); dev friction: missing vehicle sources can leave the suite green (the 4x4 tests print a skip and pass) unless DARG_REQUIRE_VEHICLE_SOURCES=1 is set, source env.sh first; FFI: Box3D's sub-step count and step rate trade against each other only above 240/4 for drift; correctness: five hill-foot seams drop under the 3 mm yardstick at 240/8 (improvements, listed in loader/crossings_test), road sink falls 65.93 to 6.27 mm; performance: step cost about 0.4 ms p95 at the valid rates; separation: rate and sub-steps live in content, the budget in sim/stepper
- [x] process: three edit-rule lapses (sed -i twice, one python heredoc) while moving fixtures; Read/Edit/Write only from here
- [x] backlog: the cost workload's 60/4 run leaves the runup (1673 stray contacts), an invalid workload; worth a look why a 60/4 tyre sinks into the ground at that speed
- [x] decision: the launch fixture is one single-ground Launched.of shared by the rig's test and the gate (both give 2.12 mm; the 2.07 came from two coincident ground slabs and a start at z = -20)
- [x] process: review fixes found the physics gates ran at production rolling resistance, the stop bound relaxed, and S3 probes at a mixed 60/8; each is now parameterised by (Hz, sub-steps) together with the 60/4 control kept; the lesson is in L-PW4MDMU5EN6737TY, and round 5 added that every approved bound needs an injected boundary case through the real judge (inclusive limit passes, just over fails)

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 step rate shipped at 240/8; stepper budget 8/60 s
- 2026-12-16 third review: the 60/4 ridge pin accepts only an overshoot of the give up to 35 mm (mutations at -36, +30, +31.7, +36 mm: only +31.7 passes), W1.1 hub/frame/sag/lean at both zero-resistance rates, W8 real and injected landings through one judge, tools/capture comments (8 1/3 steps, three blend weights)
- 2026-12-16 second review: 60/4 stroke's-end miss pinned (not passed), scripted 144 Hz clock exact, rest penetration bound back to 1 mm with each wheel's miss pinned, W8 sink injected mutation, first failed bound named; 879 tests pass
- 2026-12-16 review fixes 1, 2, 5, 6, 7, 9 and four mutation tests: zero-resistance gates, W's stop bound restored, shared launch fixture, valid cost workloads, probes at (Hz, sub-steps) with 60/4 controls; 877 tests pass
- 2026-12-16 review fixes 3, 4, 8: stepper counts integer clock ticks (no slack, remainders never negative), tuning refuses step_hz under 8, exact-clock tests with a 36.5-step stall
- 2026-12-16 owner answered the five calls (2026-12-16): launch 2.5 mm inclusive, shipped ridge structural, 60/4 ridge exception in (30, 35] mm, rest penetration 1.25 mm, 2 m sink bounded; applied in code, DESIGN and Evidence; full suite 880 passed with DARG_REQUIRE_VEHICLE_SOURCES=1, tools/check clean, tools/smoke 6 passed
- 2026-12-16 phase execute → finalize
- 2026-12-16 finalize: harvested D-M3OFNTT5HZPYBTQW D-RROSXRHNS2OXYSRJ D-CFUXNLI7CECWZBD7 D-5PTXP67D6PVU3I5H, L-GBJE3RKRIO62ISPK L-PW4MDMU5EN6737TY, B-QMQZKAEOHHJYSMRR B-OL2FC6ITFH6L7KHE; process friction (three edit-rule lapses) goes in the commit message
- 2026-12-16 round 5: DESIGN section 1 states the 2 m sink bound; the launch (2.5 mm, standing 2 mm), rest penetration (1.25 mm), shipped ridge (30 mm, 30 deg), landing sink (exactly 50 mm) and the 60/4 pin's cap (exactly 35 mm) each have an injected case at the limit and just over, through the real judge
- 2026-12-16 round 6: boundary tests read the owner's figures as literals (launch 2.5/2.51, standing 2/2.01, penetration 1.25/1.26, sink 50/50.01, control cap 35/35.01, ridge 30/30.01 mm and degrees); mutating LAUNCH_TRAVEL_MOST to 3 mm failed the launch test, then reverted
- 2026-12-16 astra round 7: ready; the boundary readings sit 0.01 mm or 0.01 degrees over each bound, which is the resolution the lead accepts (asserting the constants as well would only restate them)
