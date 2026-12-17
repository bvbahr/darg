---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the tangent impulse per sub-step is read with step_first (L-XA6NABPWJOD6DP7I) and set against the drive's thrust, and the slip learning says whether the lift is part of it
---

# task/anchor-traction

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-RQXNALUINBUGZYJY Measure whether the anchor lift costs a rolling car its traction

### Why
Box3D clamps the friction impulse by the same pass's normal impulse (contact_solver.c, friction times totalNormalImpulse). A sub-step whose relax pass reads a zero normal impulse therefore carries no friction either. At 15 m/s on 60 Hz x 4 that is the last two of four sub-steps (L-AVTHOATPZEICXE2S). It may bear on the driven rig's slip (L-DLDEIM7MAO5ODURB) and on braking.

### Done-when
- the tangent impulse per sub-step is read with step_first (L-XA6NABPWJOD6DP7I) and set against the drive's thrust, and the slip learning says whether the lift is part of it

### Notes
From task last-impulse (U-PJKMRK3MJOXJMXHK). Untested candidate from the same task: the hub's sink grows with the roll in a step. A free sphere turning about the vertical sinks 0.08 mm at 60 Hz x 4 and 15 m/s, against 6.4 mm for a rolling one at the step's end (1.2 mm at 240 Hz x 8). The rig's corner sinks 3.3 mm at 240 Hz x 8, against 1.1 mm with the spin held at zero.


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
