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
Measure, then mutate.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### Disproofs, written before measuring
- 0.8 pedal: any wheel's lag 1 - omega R / v over 0.2 (60/4) or 0.1 (shipped), with the precondition (each rear's rear_grip_torque over 0.8 x 850 N m) holding. A precondition that fails makes the gate vacuous: reported, not passed.
- Full pedal, at either rate: the lighter rear's (smaller mount.share) least ratio outside [-0.05, 0.05], or any other wheel's outside [0.75, 1.1]. The preconditions: the heavier rear's rear_brake_margin over 0, its rear_lock_hold under 0, the lighter rear's rear_lock_hold over 0.
- Coverage: any wheel whose count of finite, forward-moving ratios over the window differs from 133 (60 Hz, ticks 18 to 150) or 529 (240 Hz, ticks 72 to 600).
- The bounds are DESIGN section 4's, taken as given and not derived from a run; no bound is moved.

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
- 2026-12-17 preconditions computed: RL hold +21.4, RR hold -25.9, RR margin 0.0703, grips 893.9/950.4 against 680
