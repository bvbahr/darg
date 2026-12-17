---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - W5 and W7.1 run on the 4x4 (classic_fixture::w_4x4) in src/assets/classic_w_turn_grip_test.pmr, W's bounds at 60/4, no pin
  - W7.2 gains the unswitched control, matching the switched run bit for bit up to the switch
  - the patch rule of DESIGN:125 runs in code on the control figure and its outcome is printed; a 0.35 outcome or neither gates the unit on the owner
  - B-QLEIBHNCT5GDXGXW and B-2JWDYYZF2FYR6WIU restated with the 4x4's result, and the slice's comparison table under T4 filled for W5, W7.1, W7.2
  - every added or changed bound has its disproof written before measuring and a mutation that fails it, in Evidence
---

# task/w-turn-grip-4x4

## Purpose
Rows W5, W7.1 and W7.2 of DESIGN's section 4 on the 4x4, with W7.2's matched unswitched control and the patch rule that reads it
(DESIGN:125), so that the box car's W5.3 and W7.1 pins (B-QLEIBHNCT5GDXGXW, B-2JWDYYZF2FYR6WIU) are not carried to the 4x4.

## Scope
In: src/sim/{turn,grip_change}_fixture.pmr and their box car callers; new src/assets/classic_w_turn_grip_test.pmr; the two backlog
items; the comparison table under T4; PLAN.md:122 only if the rule moves the patch (it does not here unless Evidence says so).
Out: W3.4's patch, any W bound or window, lateral_fixture (read only), the box car's figures (they stay unchanged until T6).

## Context & constraints
The 4x4 is `classic_fixture::w_4x4`, judged at 60/4, no pin (P9). The box car's callers pass the old expectation
(`turn_fixture::Expectation.KnownToMiss`) and DESIGN's patch (`grip_change_fixture::PATCH_FRICTION`, 0.4).
Build and scratch: /scratch/agent1/darg/U-JTB5EIT35SCKZCAS (baseline.txt is P5's baseline: 997 passed at 01fd0d60).

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### Disproofs, written before the first 4x4 run
- W5.1, W5.2, W5.3, W7.1: W's own bounds, unchanged. Each is disproved by its figure falling outside its band at 60/4 (a verified
  miss is then P9's, with the shipped-rate figure beside it; Q-O2).
- W7.2 prefix: any compared field of any sample from the first through the switch sample differing between the switched and the
  unswitched run. Both run the same code (`GroundRun.drive`), so a difference is a harness defect or the world's own non-determinism.
- W7.2 control: a lateral acceleration over [switch + 0.3, switch + 1.5] s at or under 1.1 x tyre_friction x 0.35 x g is the rule's
  third outcome (stop for diagnosis); at or under the 0.4 requirement but over the 0.35 one, the 0.35 outcome (the owner's word).
  The control's last sample must reach switch + 1.5 s and its window must be readable.
- W7.2 next step: more than 1.05 of the new friction's grip in the step after the switch, or in the six after.

### Mutations (logs in /scratch/agent1/darg/U-JTB5EIT35SCKZCAS/mutations/, each reverted, none committed)
Each defect was put in, the intended assertion failed (not the build), and the defect was taken out. Mutations ran with CHOSEN_PATCH at 0.35 so that W7.1 and W7.2 pass unmutated; the baseline (R2_M01) then fails only W5.3's reach (0.6176). Its conditional figures: the 4x4's W7.2 next-step and six-step grip 0.8006 and 0.8252 against the 1.05 bound (the control's, run on the old friction, read 1.3110 and 1.3042 over it, which is what M09 and M10 below rely on); the W5.3 scan grip 0.8876 against 0.525 (so the x 0.5 mutation changes nothing a bound sees except friction); the W7.1 scan 0.8405 at 0.35.
Round 1 fixes: the test-level assert that the control's window was reached and readable came before the fixture and stopped the 4x4 there; it is dropped, the fixture's own control lines (reach, readable, same switch sample, bit for bit) stand, and the rule assertion still comes after the fixture. Logs of the rerun mutations are the R2_ files.
- Patch rule: the passing choice 0.35 changed back to 0.4 makes the rule assertion fail: "the patch rule gives the chosen patch" (R2_M00; before, the 0.4 choice was the shipped state, not a mutation).
- Chassis touches nothing read off the wheel body (R2_M02): on the 4x4, W5.3's line, W7.1's line, W7 variant's line and the W7 variant control's own "touches nothing in the control window" line (the one at fixture :511) all fail, each reached because the test-level assert is gone.
- Control 1e-3 m/s faster: the bit-for-bit line fails at sample 0 velocity (M03); control's ground role mapped Other: fails at sample 1 (M04).
- Control run cut to switch + 1 s, the control's alone (R2_M05): on the 4x4 only "W7 variant control: the unswitched run lasts to 1.5 s after the switch" fails (beside the baseline's W5.3 miss).
- Control's switch index one later than the switched run's, alone (R2_M20): only "W7 variant control: the runs have the same switch sample" fails on the 4x4.
- A run's patch laid at 0.5 or switch to friction + 1e-3 or returned read-back + 0.01: the read-back lines fail (M06, M07, M08).
- Friction set one step late: step-after grip 1.311 fails (M09); seven steps late: six-step grip 1.304 fails (M10).
- patch_limit x 1.6: W7.1 on-share 0.516 and the switched share 0.564 fail (M11).
- Roll from the x-axis angle, yaw +1.51, slip against the car's right, spin +3.01: roll 91.98, yaw ratio 2.61, slip 92.6, spin 3.67 fail (M12).
- Curvature x 1.6: before-share 0.618 fails; zero-length on window fails; scan denominator x 0.5: scan 1.681 fails (M13).
- Patch moved 50 m (R2_M14): the all-four-wheels-on-patch, last-wheel-left and before lines fail and the report ends with "3 bounds failed", no panic of an index: `crosses_a_patch` now ends its report after those three lines when a run has no windows (before, it panicked at lateral_fixture.pmr:38, index -1, because before_last was -1). The box car's W7 test ends the same way.
- RECOVERY_SECONDS read as 100: "the last wheel left the patch and a full second follows" and end side-slip 6.61 fail (M15); before window required to be 600 steps: the "before" coverage line fails (M16).
- W5.1 inner reference + 2.1 deg: both angle lines fail; start 0.03 m off: displacement 0.0302 fails; W5.2 count from 2 x step_hz: window line and yaw ratio fail; curvature from 1.2 x the lock tangent: yaw ratio fails (M17).
- W5.2 steer negated: yaw-sign and rolls-outward lines fail; W5.3 scan grip x 0.5 (friction 1.775 fails), outward roll reference x 2.5 (3.557 against [5.18, 12.09] fails), tilt off the forward (90.15 deg fails) (M18).
- W5.3 reach judge reference grip x 1.4 (M19): this is evidence for the judge shared with the box car and the 4x4 at 240/8 only, not a passing 60/4 baseline: the 4x4 misses at 60/4 already (0.6176), so the mutation was run at 240/8, where the figure goes 0.8852 -> 0.6323 (the factor 1.4) and fails.

### Arena peaks and wall times
- Peaks, debug and release the same: the test arena holds the 107,428,784 B rig derivation (x 1.5 = 153.7 MiB, taken to 160); fixture arenas 34 KB (W5.1), 318 KB (W5.2), 145 KB (W5.3), 342 KB (W7.1), 379 KB (W7.2); the control run 0.38 MB (x 10 = 4 MB). No arena needed a resize.
- Wall times: debug W5.1 0.84 s, W5.2 1.0 s, W5.3 0.9 s, W7.1 1.02 s, W7.2 1.03 s (file 5.0 s); release per test, apart from the build (invocation wall less `--time`'s compile total less the 0.163 s start-up of a filter that matches nothing, 0.203 s wall less its 0.04 s parse and check): W5.1 0.432 s, W5.2 0.611 s, W5.3 0.516 s (the runner prints 0.51 s), W7.1 0.654 s, W7.2 0.646 s, from five complete runs (file 4.7 s). A 10 s default timeout leaves room.
- Box car: the full suite after the change differs from the baseline only by added lines; 999 passed, 3 failed (the three local 4x4 misses, pending CI).

### Local misses at 60/4, pending CI (P9: no pin)
These are local misses, not yet P9-verified: CI has not run (the lead pushes a draft PR for it). W5.3 reach 0.6176, W7.1 on-share 0.7770, and W7.2's rule line (outcome 0.35). Shipped-rate diagnosis (240/8, temporary edit of Config.standard, reverted): W5.3 0.8852 passes, W7.1 on-share 0.9896 passes with end side-slip 7.80 deg failing 5, control 4.2125 m/s2 so the rule would keep 0.4, W7.2 passes. Log: /scratch/agent1/darg/U-JTB5EIT35SCKZCAS/t4_shipped_rate.txt.
- Astra r2 (01MA1SVJJ62TRQ1JMSY79Z7KG6): ready for CI and the owner's call; its one low finding (the guard comment) fixed by the lead.
- P9: CI on draft #123 (run 50035525710) fails exactly the three local misses with the same figures: W5.3 0.61762124 [0.8, 1.05]; W7.1 on-share 0.7769588 [0.8, 1.2]; W7.2 rule line; 999 passed, 3 failed. The misses are verified.

## Harvest
- [ ] decision: W7's patch moves to 0.35 on the 4x4 at 60/4 (rule outcome Moves; owner-gated, Q10); main already gates 0.35 (D-2DG5BJ2GEKOAFV5T)
- [ ] learning: the 4x4's W5.3 and W7.1 misses at 60/4 vanish at the shipped 240/8 (0.885, 0.990), but W7.1's end side-slip then misses (7.80 deg > 5); the rule's outcome differs between the two configurations (control 3.03 at 60/4, 4.21 at 240/8). Changing the rate does not make W7.1 pass: at 240/8 with patch 0.4 the end side-slip is 7.80 deg against 5, and at 240/8 with 0.35 (M19's run) the peak yaw ratio is 1.552 against 1.5 and the slip 7.827 deg. The alternatives are separate: the patch to 0.35 (Q10), a gate at 240/8, and for each remaining miss either a tracked exception or a specification change (Q-O2); none is chosen here
- [ ] learning: a W7 run that never reaches the patch had no before window (before_last -1) and panicked on an index; `crosses_a_patch` now ends its report after the three window lines
- [ ] backlog: B-QLEIBHNCT5GDXGXW and B-2JWDYYZF2FYR6WIU restated with the 4x4's figures
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 W5.1 and W5.2 pass on the 4x4; W5.3's reach share misses at 60/4 (0.6176 against [0.8, 1.05])
- 2026-12-17 W7.1 on-share misses at patch 0.4 (0.7770 against [0.8, 1.2]); passes at 0.35 (0.8259)
- 2026-12-17 W7.2 control added and bit-for-bit prefix holds; control 3.0317 m/s2 gives the rule's 0.35 outcome (owner-gated)
- 2026-12-17 mutations done (M00-M19), all reverted; arena peaks and times recorded
