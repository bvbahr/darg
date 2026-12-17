---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - Each fixture arena is derived from its measured peak, with a written margin (P7 of the w-on-4x4 plan).
  - every arena changed is measured (peak recorded in Evidence) and a mutation that grows past the new cap fails the test, not the build
---

# task/fixture-arenas-to-peaks

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-UIUXQCFZDPODDQW6 Shrink the fixture arenas to their measured peaks

### Why
The brake fixtures' arenas are 64 MB and 128 MB, but their peaks stay under 1 MB (the largest is 713 KB). Each test reserves far more than it uses, and a cap far above the peak cannot catch a growth defect.

### Done-when
- Each fixture arena is derived from its measured peak, with a written margin (P7 of the w-on-4x4 plan).

### Notes
- The peaks were measured in w-brake-4x4 (U-IK67D4DVUIO4LGVW).
- Measure the other fixtures before resizing them.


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
