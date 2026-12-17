---
phase: execute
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
T1 (#118) gives rear_grip_torque, rear_brake_margin, rear_lock_hold and classic_fixture::w_4x4. L-VTW2XTKXRWXHV4DU: on the 4x4 RR locks at the full pedal while RL holds, so the lighter rear is the one the full-pedal gate expects to lock, judged by the brief's bounds.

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
| m1-rear-sign-flip, m2-front-sign-flip | the 0.8 pedal's brake torque sign flipped on the rear / the front wheels | that axle's wheels' lag at both rates (lags 1.87 to 1.99) |
| m3-grip-mu-half | the grip torque halved (RL 447, RR 475) | the grip torque exceeds the commanded 680, both rears, both rates |
| m4-margin-whole-transfer | the margin given the whole transfer (-0.3234) | full-pedal precondition (a), both rates |
| m5-lock-hold-whole-transfer | share 1 (RR hold +249.9) | precondition (b); T1's oracle test fails too |
| m6-lock-hold-no-transfer | no transfer (RL -303.2) | precondition (c), (b) still passes |
| m7 / m8 lighter plus / minus 0.11 | the lighter rear's ratio moved | its [-0.05, 0.05] bound (0.109 / -0.111), both rates |
| m9 / m10 others' radius 0.5 / 1.5 | the others' ratio scaled | FL, FR and RR each fail [0.75, 1.1] (0.40 to 0.50 / 1.20 to 1.49) |
| m11a, m11b | one tick in sixty skipped / run ends at 2 s | all 16 per-wheel window-count assertions (4 wheels x 4 tests) |
| m12 | wheel spin halved and shifted | every coverage and surface assertion; W3.4's coverage by m17 |
| m13 | spin radius 1.1 | W3.2 and W3.3 front fine spin error (0.1046 > 0.03) |
| m14-m16 | the W3.1, W3.2, W3.3 readouts changed | W3.1 distance, heading, lateral, dive, run length, after-stop; W3.2 deceleration, valid steps, directional, contact load, front coverage; W3.3 heading, deceleration, contact load |
| m17-m20 | the W3.4 readouts, window, held shape, deadline | patch deceleration, recovery, coverage, window, held, slows_by, deadline each fail alone |

Bounds are DESIGN section 4's, given; each bound is a per-wheel assertion and each of the four wheels failed under the mutation aimed at it (m1/m2 per axle, m7 to m10 per wheel).

### Arenas (P7), bytes; nothing resized
Outer test arenas (256 MB each): 107,428,784 in debug and release, the shared vehicle load. Fixture arenas, the same in debug and release: W3.1 159,208 of 64 MB; W3.2 713,320 of 128 MB; 0.8 pedal 86,128 (60 Hz) and 320,128 (shipped) of 128 MB; full pedal 85,344 and 319,344 of 128 MB; W3.3 430,840 of 128 MB; W3.4 193,624 of 64 MB. All pass, so none is resized.

### Wall time
Debug, per test (from the runner's lines on the mutation runs): W3.1 0.84 s, W3.2 1.15 s, 0.8 pedal 0.84 s (60 Hz) and 0.93 s (shipped), full pedal 0.83 s and 0.93 s, W3.3 1.01 s, W3.4 0.87 s. All eight together: 7.8 s debug, 6.3 s release, each including the build. Full suite: 2m0s before, 2m5s after (debug); 1m22s release.

### Checks
`mise run fmt`, `mise run check`, `mise run test` (1005 passed), `mise run test -- --release` (1005 passed) and `mise run test-timing` (1 passed) all pass. `mise run box3d-test` not run: no Box3D binding source is touched.

### Differences between the brief and the code
- The lag gate is the least ratio at or above 1 - lag, the lag printed beside it; this is the same bound as W-ON-4X4's wording.
- The filter `full_pedal` also matches T1's oracle test, so m5 shows two failures.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: on the 4x4 the full pedal locks only the lighter rear (RL) at both rates; RR reaches 0.80 at 60 Hz and 0.95 at 240 Hz, as the Goose line's figures did (0.807 / 0.925). Gating each wheel by its own least spin ratio, with T1's margin and hold as preconditions, makes a vacuous gate a reported failure.
- [ ] learning: toolchain: a `mut` is only for pointer parameters; locals take `&mut x`; global initialisers are compile-time constants; a bare float literal can infer f64. Correctness: a test-name filter such as `full_pedal` also hits other files' tests. Performance: each test costs about one second in debug; arenas peak far under their size (largest 713 KB of 128 MB), so the arenas are oversized by two orders of magnitude, left as they were. FFI and separating pomar from Box3D: nothing touched.
- [ ] backlog: the fixture arenas (64 and 128 MB) hold peaks under 1 MB; shrinking them is a change of its own.
- [ ] process: the Bash hook rejecting recursive-search shapes blocked plain `rg` pipes once; the mutation helper in env.sh saved a log per mutation.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 preconditions computed: RL hold +21.4, RR hold -25.9, RR margin 0.0703, grips 893.9/950.4 against 680
- 2026-12-17 W3.1, W3.3, W3.4 and W3.2 (W's and the added runs at 60/4 and shipped) pass; added-gate mutations M1-M11 done
- 2026-12-17 evidence, comparison table and harvest written; release, check, test-timing pass
