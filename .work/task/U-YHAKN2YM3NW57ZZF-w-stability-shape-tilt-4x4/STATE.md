---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - W9 (every 4x4 cell judged, 15/1 included, with fine_step_cell and repeats_to_the_bit), the workers' agreement and placed height, W10.1, W10.2 and W12 run on the 4x4 in src/assets/classic_w_stability_shape_tilt_test.pmr with every gate W-ON-4X4.md's T5b brief sets
  - resists_by_the_spec and slows_by_the_rolling_resistance take the vehicle's own rolling resistance with a precondition that it is over 0, and the box car's figures are unchanged
  - B-MQZM3AZ76IWF3Y2H is restated with the 4x4's 15/1 figure and the slice's comparison table under T5b is filled
  - every added or changed bound has its disproof written before measuring and a mutation that fails it, in Evidence
---

# task/w-stability-shape-tilt-4x4

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Disproofs written before the first 4x4 run (W-ON-4X4.md T5b): W9 any judged bound failing in any cell, two runs or worker counts differing in any bit, a placement more than 1e-5 m from placement_offset; W10.1 a loss over 3 % or a vertical RMS over 0.5 m/s2 (the boundary itself is judged inclusive, W's `within`, as T3 did for its tilt: lead's decision), a start-speed share outside [0.97, 1.03]; W10.2 a deceleration outside [0.7, 1.3] x r g, or r not over 0; W10 coast a differential outside r +-30 %; W12 a side's angle outside [0.8 theta - 0.5, theta + 0.5] degrees about its own theta, a threshold run leaning away from its side. Baseline of the box car: /scratch/agent1/darg/U-YHAKN2YM3NW57ZZF/baseline.txt (997 passed, 0 failed, 1m57s).
- Gates and derivations: PLACEMENT_TOLERANCE 1e-5 m (workers_fixture), far above f32 rounding near 1 m (1.2e-7) and far below the 7 mm of a car built at the ground; W10.2 and the W10 coast take r from vehicle.spec.tyre.rolling_resistance with an assert r > 0 before any run (the box car's callers set 0.015, its figures read the same: 0.14715001 / 0.9968136, 0.014941317); every other bound is W's, unchanged. W9 takes the expected miss as an argument: BOX_CAR_UPPER_STOP_MISS (15/1) from wheel_stability_test, none from the 4x4 test.
- Local figures (debug, DARG_REQUIRE_VEHICLE_SOURCES=1, local pending CI): 13 new 4x4 tests pass, whole suite 1010 passed / 0 failed in debug and in release (997 before: the box car's 997 read the same except W10.2's labels, now 'r g' for '0.015 g', figures 0.14715001 and 0.9968136 unchanged, and one added line in the box car's workers test, placement 0.0 m). The 4x4's W9 15/1 upper stop is 0.013474554 m (bound 0.1): passes; the box car's 0.13470533 is its expected failure. W12 tips at 44.6875 (+x, theory 49.779, band 39.323 to 50.279) and 43.4375 (-x, theory 48.022, band 37.918 to 48.522), each over toward its side. Figures table: slice STATE.md ### W-on-4x4 comparison, #### T5b.
- Arenas (P7), mem::usage peak read in every test under mise run test and mise run test -- --release, identical in both: vehicle arena of each 4x4 test 107 428 784 B (cap VEHICLE_BYTES 128 MiB, about 25 % over the peak, the size the other 4x4 W tasks use); W9 cells 4 507 016 B (1 ms cell 18 734 216, repeats 3 404 200; cap 64 MB); workers 41 376 B, coasts 1 419 528, steering 291 850, W10.2 315 208, coast 193 624, tilt 96 808 (caps 16 MB); W12's label arenas 1 278 and 1 452 B against 1 MiB; VEHICLE_BYTES then lowered to 128 MiB (peak 107 428 784 B, about 25 % spare) to match the other tasks, and the whole suite rerun at that size. No arena failed, none resized; temporary measurement lines (mem::print_usage) were not committed.
- P3 timing, one complete passing test each, wall minus compile total from --time minus the start-up of a filter matching nothing (0.169 s net in debug and in release; /scratch/agent1/darg/U-YHAKN2YM3NW57ZZF/timing.txt, timing.sh): debug net s: 15 Hz 1.36, 30 Hz 1.48, 60 Hz 1.63, 120 Hz 1.97, 240 Hz 2.60, 1 ms 2.74, repeats 1.12, crowd 1.58, coasts 1.45, steering 0.83, W10.2 0.96, coast 0.89, tilt 1.25; release net s: 1.03, 1.22, 1.27, 1.56, 2.18, 2.34, 0.73, 1.18, 1.06, 0.44, 0.56, 0.52, 0.69. mise run test-timing alone: 1 passed, 0 failed. The whole 4x4 file runs in 21 s in debug.
- Checks: mise run fmt, mise run check (exit 0), mise run test 1010 passed 0 failed, mise run test -- --release 1010 passed 0 failed, mise run box3d-test 118 passed 0 failed, mise run test-timing 1 passed 0 failed. CI: pending, not pushed.
- Mutations W9 (patches and logs /scratch/agent1/darg/U-YHAKN2YM3NW57ZZF/mut, each reverted and git status checked). m1-w9-cells.patch: NaN sample appended to the trace, speed +60.01, spin +30.01, lower and upper travel +100.11, pitch and roll read as the car's up from world Z and X, ride difference + bound + 1e-3, throttle theory x1.3, rest speed +0.0051. 4x4 (m1-drive.log, m1-creep.log): every label FAILs in every cell that judges it: finite 15 of 15 cells and the 1 ms cell; speed (67.74 at 15/1) and spin (30.29) 15 of 15; lower stop 100.02 and upper stop 100.12 at 15/1, 15 of 15, the 15/1 cell judged; pitch 89.92 and roll 89.54 at 15/1, 15 of 15; ride 13 cells (15/1 and 30/1 record only; 0.0674 against 0.05 at 15/4); throttle share 9 cells (60 Hz and finer; 0.7704 against 0.9 at 1 ms); rest speed 0.0051 against 0.005. Box car, same patch: the same counts, except the upper stop 14 of 15 (its 15/1 expected-failure check holds past 0.1, so it still passes). m2-bits.patch: same_bits as ==, second drive's body 0 x +1e-3, four-worker drive's body 0 x +1e-3: the three labels (+0/-0, twice, 1 and 4 workers) FAIL on the 4x4 and on the box car.
- Mutations workers (m3-workers.patch, m3.log): build at y = 0: the 4x4's furthest stand 0.0069999993 m against 1e-5 FAIL (the box car's placement offset is 0, so its figure stays 0.0 and that assertion cannot fail on it; the 4x4 test is its proof); touching count / 1000: 2 against 800 FAIL, one worker and four, on both cars; tasks compared with its own: 0 of 180 splittable steps split FAIL, both cars; four-worker last body x +1e-3 after the placement was read: same crowd FAIL, both cars. Mutations shape (m4-shape.patch, m4.log, m4-w102.log, m5-nan-coast2r.patch, m5.log, m5b.log, m6-precondition.patch, m6a.log, m6b.log): loss denominator x1.1: loss 0.0909 against 0.03 FAIL (4x4 and box car); start speed share /1.1: 0.9081 (box 0.9081) against 0.97 FAIL; g added to the vertical acceleration: rms 9.810 against 0.5 FAIL (both); NaN sample in the settled run: finite FAIL and the RMS FAIL too, nan against [0, 0.5] (both cars; m5.log:9,22; the loss and the start share stay as they were; the +g defect was run apart because a NaN also turns the RMS to nan); W10.2 expected 2 r g: share 0.4983 (box 0.4984) against 0.7 FAIL; coast reference 2 r: band 0.021 to 0.039 against 0.014944 (box 0.014941) FAIL; preconditions: the 4x4's W10.2 and coast given w_4x4, and the box car's callers not setting 0.015: the assert panics 'rolling resistance ... is 0.0' in all four, before any run.
- Mutations W12 (tilt_fixture; m7*.patch and logs): band x1.3: 44.6875 against 51.27 to 65.21 (+x) and 43.4375 against 49.44 to 62.93 (-x) FAIL, box car 44.0625 against 50.68 to 64.47 on both sides; bank_at ignoring the sign: the -x run's roll -103.13 where positive is asserted FAIL (+x passes), box car -69.47 FAIL; LAST_DEGREES 35: found false, tips-by-85 FAIL both sides, both cars; stillness run at 85 degrees (the brief's defect for 'lean <= 60'): does NOT fail that label, the lean reads 30.000 (+x) and 22.340 (-x) on the 4x4, 26.03 and 26.06 on the box car, because the car at that bank slides rather than tips; its drift fails (37.60 and 37.80 m against 0.05, box 37.64); the guaranteed fallback, the judged lean + 60.01 (a shift over the band's width 60): 62.36 and 62.37 on the 4x4, 62.29 on the box car FAIL; ground friction x0.001: drift 21.81 m on both sides against 0.05 FAIL (4x4 and box car); NaN sample appended to the 30-degree run: 'every bank's run stays finite' FAIL both sides, both cars.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: W9's 4x4 cells all pass the design's 0.1 m travel bound, 15/1 included (0.0135 m), so B-MQZM3AZ76IWF3Y2H is the box car's alone; recording the 4x4's and the box car's figure side by side is what showed it (no cause claimed) → restated in B-MQZM3AZ76IWF3Y2H
- [x] learning (correctness): a mutation brief's defect can fail to reach its assertion: W12's stillness run banked at 85 degrees leaves the lean at 30 and 22 degrees because the car slides instead of tipping; a shift over the band's width is the guaranteed fallback, so each defect must be run before it is trusted → L-ODQJEOBEWX4MDXJ6
- [x] learning (performance): every arena a 4x4 W row uses is small; the only large one is the 107.4 MB the rig load takes, held in the test's own arena, and the fixtures' 16 MB and 64 MB arenas peak at 18.7 MB at most, so none needed resizing → already L-TWFPA7QW46CPPUYG
- [x] process: a coder cannot keep the pre-commit hook honest and a temporary peak-reading edit at once: the measurement edit was kept out of the commit by a local WIP commit and a soft reset; a task-level scratch env.sh and a P3 timing script made each rerun one line → retrospective: nothing to change, the WIP commit is the sanctioned way to set work aside
- [x] backlog: stability_fixture's expected miss is one cell (a ?Cell), since zero-length arrays are refused and no empty slice exists in pomar; T6 deletes BOX_CAR_UPPER_STOP_MISS with the box car and can then drop the argument → B-WKWHHAZLUVTYKQDX

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 fixtures take the expected miss, the vehicle's rolling resistance and assert placed; new test file written
- 2026-12-17 W9 judged on every 4x4 cell (15/1 included: upper stop 0.0135 m); workers and placed pass; W10.1, W10.2, W12 pass in debug (local pending CI)
- 2026-12-17 W10.1, W10.2 and W12 pass; the mutations are done (patches and logs in /scratch/agent1/darg/U-YHAKN2YM3NW57ZZF/mut)
- 2026-12-17 phase execute → finalize
