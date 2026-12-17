---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - W3.1, W3.3, W3.4 and W3.2 (W's) run on the 4x4 (classic_fixture::w_4x4) in src/assets/classic_w_brake_test.pmr with W's bounds at 60/4, which wheel locks recorded
  - W3.2's added runs at 60/4 and shipped hold their preconditions and bounds as W-ON-4X4.md's T2b brief sets, with exact window counts (133 and 529 per wheel)
  - the slice's comparison table under T2b is filled for W3.1-W3.4
  - every added or changed bound has its disproof written before measuring and a mutation that fails it, in Evidence
---

# task/w-brake-4x4

## Purpose
Run W3 (locked, pedal, handbrake, patch) on the 4x4, with W3.2's added gates at 0.8 pedal and full pedal, at 60/4 and shipped (T2b of W-ON-4X4.md).

## Scope
In: src/sim/brake_fixture.pmr, src/assets/classic_w_brake_test.pmr, the comparison table under `#### T2b`.
Out: theory_fixture (T1's), any W bound, the box car's callers' figures.

## Context & constraints
T1 (#118) gives rear_grip_torque, rear_brake_margin, rear_lock_hold and classic_fixture::w_4x4. L-VTW2XTKXRWXHV4DU (as corrected on pomar, ec74ad35): theory's prediction is conditional. A positive lock hold sustains a lock, so a locked RL (hold +21.4 N m) stays locked and a locked RR (hold -25.9 N m) cannot; RL's rolling margin (+0.0071) is inside the model's approximation, so theory cannot say whether RL starts to lock. The observed fact is separate: the runs show RL locking and RR rolling, at both rates. The full-pedal gate takes the lighter rear (RL) as the one that locks, judged by the brief's bounds, and the preconditions are theory's conditions, not the observation.

## Next
Done on the branch; the lead reviews, merges and runs CI (the CI verdict cells are pending).

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### Disproofs, written before measuring
- 0.8 pedal: any wheel's lag 1 - omega R / v over 0.2 (60/4) or 0.1 (shipped), with the precondition (each rear's rear_grip_torque over 0.8 x 850 N m) holding. A precondition that fails makes the gate vacuous: reported, not passed.
- Full pedal, at either rate: the lighter rear's (smaller mount.share) least ratio outside [-0.05, 0.05], or any other wheel's outside [0.75, 1.1]. The preconditions: the heavier rear's rear_brake_margin over 0, its rear_lock_hold under 0, the lighter rear's rear_lock_hold over 0.
- Coverage: any wheel whose count of finite, forward-moving ratios over the window differs from 133 (60 Hz, ticks 18 to 150) or 529 (240 Hz, ticks 72 to 600).
- The bounds are DESIGN section 4's, taken as given and not derived from a run; no bound is moved.

### Result
No verified miss: all eight tests pass at the first run (figures in the slice STATE.md, `#### T2b`). Logs under /scratch/agent1/darg/U-IK67D4DVUIO4LGVW: baseline.txt (unchanged branch, 997 passed), after.txt (1005 passed, 2m5s), release.txt (1005 passed, 1m22s), arena-debug.txt and arena-release.txt. The diff of after.txt against baseline.txt (baseline-diff.txt) holds only added lines: the 4x4's lines, the per-wheel "which wheel locks" records and the right rear margin record in brakes_by_the_pedal; no box car line changed.

### Mutations (each applied, the intended assertion seen failing, reverted, tree clean; logs in mut/)
| log | defect | failed assertion |
|---|---|---|
| m1-rear-sign-flip | the minimum spin ratio the 0.8 test reads is negated on the rear wheels | the rear wheels' least ratio at least 1 - lag: RL -0.868 and RR -0.882 against [0.8, inf] at 60 Hz, RL -0.988 and RR -0.987 against [0.9, inf] at shipped; the fronts pass (0.896, 0.907; 0.993, 0.993) |
| m2-front-sign-flip | the same negation on the front wheels | FL -0.896 and FR -0.907 against [0.8, inf] at 60 Hz, FL -0.993 and FR -0.993 against [0.9, inf] at shipped; the rears pass |
| m3-grip-mu-half | the grip torque halved (RL 447, RR 475) | the grip torque exceeds the commanded 680, both rears, both rates |
| m4-margin-whole-transfer | the margin given the whole transfer (-0.3234) | full-pedal precondition (a), both rates |
| m5-lock-hold-whole-transfer | the hold's load share is 1 (RR hold +249.9, RL +312.3) | precondition (b) "the heavier rear would not stay locked: its hold is under 0" at both rates; three tests fail: the two full-pedal tests and T1's oracle (312.3 against 21.4 for RL) |
| m6-lock-hold-no-transfer | no transfer (RL -303.2) | precondition (c), (b) still passes |
| m7 / m8 lighter plus / minus 0.11 | the lighter rear's ratio moved | its [-0.05, 0.05] bound (0.109 / -0.111), both rates |
| m9 / m10 others' radius 0.5 / 1.5 | the others' ratio scaled | FL, FR and RR each fail [0.75, 1.1] (0.40 to 0.50 / 1.20 to 1.49) |
| m11a, m11b | one tick in sixty skipped / run ends at 2 s | all 16 per-wheel window-count assertions (4 wheels x 4 tests) |
| m12 | two defects: the reading counts halved, and the fastest wheel's surface speed share shifted by +0.06 (W3.2's spin error stays 0.0131700635, so the spin read itself was not changed) | surface guarantee (the fastest wheel's surface speed share at most 0.05): W3.1 0.0602, W3.3 0.0606 and 0.0609, W3.4 0.0601; coverage guarantee (readings at least 90 % of the expected): W3.1 186 against 332, W3.2 front 528 against 950, W3.3 front 288 and rear 288 against 518 and rear 72 against 129 at 60 Hz. W3.4's coverage is not among them (42 at least 4 still passes): m17 covers it |
| m13 | the spin read scaled by the radius 1.1 | front fine spin error within 0.03: W3.2 0.1046, W3.3 0.1045 |
| m14 | W3.1's reference distance halved (denominator 4a for 2a), heading +2.5 deg, lateral +0.2 m, pitch +2.0 deg, hold time +4 s, distance after the stop +0.03 m; W3.3's heading swing +16 deg | W3.1: stopping distance share 1.993 against [0.9, 1.1], heading 2.507 against 2.0, lateral 0.2002 against 0.15, dive +0.792 against [-1.774, -0.591], distance after stop 0.0371 against 0.02, and "the run lasts two seconds past the stop"; W3.3 largest heading 17.19 against 15.0 |
| m15 | W3.2's predicted torque taken from the front axle alone; only every second step counted as valid; the directional test's static share raised by 0.5; the transfer added once more to the carried front share (the contact-load guarantee); the front 240 Hz reading count halved (W3.3's contact-load line fails with the same transfer defect) | W3.2 deceleration 5.4214 against [2.538, 2.979], valid-steps, directional, front coverage 528 against 950; contact-load guarantee: the transfer's front share less Mah/L = -0.1370 against +-0.006955 (W3.2) and -0.0787 against +-0.004927 (W3.3), each over twice its allowance |
| m16 | W3.3's predicted deceleration `a` doubled (2.0 * a) | W3.3 deceleration 3.0836 against [5.531, 7.039] |
| m17 | W3.4's patch reference (patch_mu g) and recovery reference (the pedal) doubled; the lock time pushed 1000 s on, so no reading lies after it | patch deceleration 3.0049 against [5.352, 6.812] (mut/m17-w34-readouts.txt:7; 3.0047 at :26 is the box car's); recovery deceleration 5.3623 against [9.440, 12.014]; patch readings 0 against at least 4; the box car's patch test fails the same way (filter `patch`): 5.4422 against [9.4396, 12.0140] |
| m18 | the window's measured test requires 100 more samples than WINDOW_STEPS | the patch window is at least six elapsed steps FAIL; deceleration on the patch 0.0 against [2.676, 3.406] |
| m19 | the "after" slab replaced by an extra ground slab at 1100 to 1200 m, so the far slab no longer holds the wheels (reconstructed: whether the shape id was substituted before or after the trace was collected, as W-ON-4X4.md:468 specifies the latter, is not recorded) | "the far slab holds all four wheels, alone" FAIL; "the pedal's deceleration is back by the deadline" FAIL; recovery deceleration 0.0 against [4.720, 6.007] |
| m20 | the recovery check's deadline moved to after.first + WINDOW_STEPS - 1, earlier than the pedal is back | only "the pedal's deceleration is back by the deadline" FAIL, held passes: the deadline leaves no eligible six-step window, so this shows the check's window arithmetic, not that recovery takes longer |

The contact-load guarantees stand on figures from run1.txt (lines 20, 29, 141, 149): at the pass the front axle's contact-load share less Mah/L is 0.00258 (W3.2, allowance 0.006955) and 0.00199 (W3.3, allowance 0.004927); the transfers they test are 0.1396 and 0.0807 of the weight. Under m15 the transfer is added once more, so the residual moves by the whole transfer: 0.1396 and 0.0807, each over twice its allowance (2 x 0.006955 = 0.01391, 2 x 0.004927 = 0.00985). The mutated residuals read -0.1370 and -0.0787.

Bounds are DESIGN section 4's, given; each bound is a per-wheel assertion and each of the four wheels failed under the mutation aimed at it (m1/m2 per axle, m7 to m10 per wheel).

### Arenas (P7), bytes; nothing resized
Outer test arenas (256 MB each): 107,428,784 in debug and release, the shared vehicle load. Fixture arenas, the same in debug and release: W3.1 159,208 of 64 MB; W3.2 713,320 of 128 MB; 0.8 pedal 86,128 (60 Hz) and 320,128 (shipped) of 128 MB; full pedal 85,344 and 319,344 of 128 MB; W3.3 430,840 of 128 MB; W3.4 193,624 of 64 MB. All pass, so none is resized. Headroom: the 713 KB maximum is the largest of the fixture arenas only (128 MB, so 0.5 % used); the outer 256 MB arenas reach 107,428,784 bytes (42 % used), the vehicle load, which is the real margin to watch.

### Wall time
Each complete, unmodified, passing test run on its own after a warm build (`mise run test -- [--release] --run NAME --time`). The runner prints a time only for a failure, so a test's time is the invocation's wall time less the compile the run reports (`--time` total) less 0.20 s of start-up (the same invocation with a filter that matches nothing, measured twice: 0.200 s and 0.206 s). Resolution about 0.1 s. Logs: the figures are from the 2026-12-17 run recorded here, not a file.

| test | debug | release |
|---|---|---|
| W3.1 locked | 0.81 s (wall 1.10, compile 0.09) | 0.41 s (wall 2.07, compile 1.46) |
| W3.2 W's pedal | 1.11 s (1.40, 0.09) | 0.79 s (2.65, 1.66) |
| W3.2 0.8 pedal, 60/4 | 0.85 s (1.14, 0.10) | 0.43 s (2.27, 1.63) |
| W3.2 0.8 pedal, shipped | 0.94 s (1.23, 0.09) | 0.56 s (2.45, 1.69) |
| W3.2 full pedal, 60/4 | 0.81 s (1.10, 0.09) | 0.45 s (2.24, 1.60) |
| W3.2 full pedal, shipped | 0.93 s (1.23, 0.09) | 0.56 s (2.41, 1.64) |
| W3.3 handbrake | 0.99 s (1.29, 0.10) | 0.61 s (2.44, 1.63) |
| W3.4 patch | 0.84 s (1.13, 0.09) | 0.47 s (2.44, 1.77) |

Full suite: 2m0s before, 2m5s after (debug); 1m22s release (builds included).

### Checks
`mise run fmt`, `mise run check`, `mise run test` (1005 passed), `mise run test -- --release` (1005 passed) and `mise run test-timing` (1 passed) all pass. `mise run box3d-test` (118 passed, 0 failed, 4.6 s; log /scratch/agent1/darg/U-IK67D4DVUIO4LGVW/box3d.txt). After the round 1 fixes all of them were run again: see the Log.

### Differences between the brief and the code
- The lag gate is the least ratio at or above 1 - lag, the lag printed beside it; this is the same bound as W-ON-4X4's wording.
- The filter `full_pedal` also matches T1's oracle test, so m5 failed three tests: the two full-pedal tests and T1's oracle `test_each_rear_wheel_locked_alone_holds_by_the_oracles_figure_at_the_full_pedal`. The filter `patch` in m17 likewise failed the box car's patch test as well as the 4x4's.
- Astra r2 (01MA1SE7WF0YCT8A5KHFRYX62N): ready after fixes, all reporting; the lead corrected m12, m17, m19, m20 and the contact-load wording.
- merged as #122 (CI green, run on the merged tree)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning (→ L-VTW2XTKXRWXHV4DU, already recorded and corrected): theory leaves RL's lock open (margin +0.0071 is inside its approximation) and says a locked RL stays locked (hold +21.4) while a locked RR cannot (hold -25.9); the run settles it: on the 4x4 the full pedal locks only RL at both rates; RR keeps rolling at 0.80 at 60 Hz and 0.95 at 240 Hz, as the Goose line's figures did (0.807 / 0.925). Gating each wheel by its own least spin ratio, with T1's margin and hold as preconditions, makes a vacuous gate a reported failure.
- [x] learning (→ L-EQWLULKPFLWPO6E2 for the filter; the arena peaks → B-UIUXQCFZDPODDQW6; the pomar language points are pomar's own AGENTS.md material, dropped): toolchain: a `mut` is only for pointer parameters; locals take `&mut x`; global initialisers are compile-time constants; a bare float literal can infer f64. Correctness: a test-name filter such as `full_pedal` also hits other files' tests. Performance: each test costs about one second in debug; the fixture arenas peak far under their size (largest 713 KB of 128 MB, two orders of magnitude over), left as they were; the outer arenas reach 107,428,784 of 256 MB. FFI and separating pomar from Box3D: nothing touched.
- [x] backlog (→ B-UIUXQCFZDPODDQW6): the fixture arenas (64 and 128 MB) hold peaks under 1 MB; shrinking them is a change of its own.
- [x] process (dropped: a host hook, and the helper is the coder's own): the Bash hook rejecting recursive-search shapes blocked plain `rg` pipes once; the mutation helper in env.sh saved a log per mutation.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 preconditions computed: RL hold +21.4, RR hold -25.9, RR margin 0.0703, grips 893.9/950.4 against 680
- 2026-12-17 W3.1, W3.3, W3.4 and W3.2 (W's and the added runs at 60/4 and shipped) pass; added-gate mutations M1-M11 done
- 2026-12-17 evidence, comparison table and harvest written; release, check, test-timing pass
- 2026-12-17 round 1 fixes: box3d-test 118 passed, per-test timings, mutation table, lock reading, T2b rows, window comment
- 2026-12-17 phase execute → finalize
