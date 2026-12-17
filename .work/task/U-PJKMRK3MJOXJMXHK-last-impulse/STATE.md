---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a probe on the rig records each sub-step's separation and normal impulse for a rolling wheel's contact points, at one and at four sub-steps
  - the cause of the zero last-sub-step impulse is shown by a test that fails when the cause is removed, or the candidate cause is ruled out with the figures that rule it out
  - L-AVTHOATPZEICXE2S is confirmed or corrected to match
---

# task/last-impulse

## Purpose
Show why a rolling wheel's contact point reads a zero normal impulse in the last sub-step, on the driven rig

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-GYIACCRNDLHBVBPU Why the last sub-step impulse of a rolling wheel is zero

### Why
TODO: the need or problem, and who has it.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
Candidate, untested: the anchor turns with the wheel for the separation but not for the impulse. A probe of the manifold's separation per sub-step on the rig would settle it.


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
