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
