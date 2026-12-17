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
  unswitched run. Both run the same code (`run_on_ground`), so a difference is a harness defect or the world's own non-determinism.
- W7.2 control: a lateral acceleration over [switch + 0.3, switch + 1.5] s at or under 1.1 x tyre_friction x 0.35 x g is the rule's
  third outcome (stop for diagnosis); at or under the 0.4 requirement but over the 0.35 one, the 0.35 outcome (the owner's word).
  The control's last sample must reach switch + 1.5 s and its window must be readable.
- W7.2 next step: more than 1.05 of the new friction's grip in the step after the switch, or in the six after.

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
- 2026-12-17 W5.1 and W5.2 pass on the 4x4; W5.3's reach share misses at 60/4 (0.6176 against [0.8, 1.05])
- 2026-12-17 W7.1 on-share misses at patch 0.4 (0.7770 against [0.8, 1.2]); passes at 0.35 (0.8259)
- 2026-12-17 W7.2 control added and bit-for-bit prefix holds; control 3.0317 m/s2 gives the rule's 0.35 outcome (owner-gated)
