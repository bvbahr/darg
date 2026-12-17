---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - W6 run 1, the 0.20 m ridge at 6 m/s, W6.1 with its matched flat coast, W6.3 and W8 run on the 4x4 (classic_fixture::w_4x4) in src/assets/classic_w_bump_landing_test.pmr with the bounds W-ON-4X4.md's T3 brief sets, at 60/4 and recorded or structurally judged at the shipped rate
  - bump_fixture exposes static_load, asserted against the golden shares within 1.1e-4 relative
  - the slice's comparison table under T3 is filled for W6 runs 1 and 2, the 6 m/s ridge, W6.1, W6.3 and W8
  - every added or changed bound has its disproof written before measuring and a mutation that fails it, per the brief's checklist, in Evidence
---

# task/w-bump-landing-4x4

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
