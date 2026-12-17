---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - W0, W1.1-W1.4, W2 launch, spin, drift, traction run on the 4x4 (classic_fixture::w_4x4) in src/assets/classic_w_rest_drive_test.pmr at the rates and with the bounds W-ON-4X4.md's T2a brief sets
  - the centred drift control's precondition holds within its derived bounds (shares sum within 1e-6, balance within 2e-6 m), or its failure is reported
  - the slice's W-on-4x4 comparison table under T2a is filled for W0, W1.1-W1.4, W2 and W2.5
  - every added or changed bound has its disproof written before measuring and a mutation that fails it, in Evidence
---

# task/w-rest-drive-4x4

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
