---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - Every W fixture derives the 4x4's corners from its own mounts (rg 'Corner.derive' src/sim -g '*_fixture.pmr' empty) and every row task gets the 4x4 one way, per W-ON-4X4.md's T1 brief
  - classic_theory_test meets T1's observable criteria within their propagated tolerances (W-ON-4X4.md, T1 'Observable criteria')
  - Goose parity's output captured whole with -v and recorded as the historical baseline before goose_parity_test and goose_car_fixture are deleted
  - Every box car figure equals the P5 baseline; check, test and box3d-test pass; each measured claim has its disproof and a failing mutation in Evidence
---

# task/w-harness-4x4

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
coder works T1 from ../../slice/U-CZPIW4VEQATBJEAG-drivable-4x4/W-ON-4X4.md (Common preamble + Brief T1)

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
