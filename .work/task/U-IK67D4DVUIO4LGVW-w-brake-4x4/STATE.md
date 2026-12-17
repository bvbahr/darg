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
