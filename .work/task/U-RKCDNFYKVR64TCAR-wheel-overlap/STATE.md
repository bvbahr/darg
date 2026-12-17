---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - S4 checks the real wheel, axle and brake boxes of the imported 4x4 against the collision filtering it uses, and the finding is recorded
---

# task/wheel-overlap

## Purpose
Show whether the imported 4x4's wheel, axle and brake boxes collide with the chassis under the collision filtering the car uses

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-HOQXW6MJCAFRV4SW Verify the axle and brake boxes against the imported wheel geometry

### Why
Tyre and rim boxes overlap the axle and brake boxes in skelly-assets' export by design (D-VRTCDD5O35MVZPRB), so the wheel bodies must not collide with the chassis. W's wheel-joint fixture tests an artificial overlap, not the imported geometry, so nothing yet shows the real overlap is harmless once S4 builds the bodies.

### Done-when
- S4 checks the real wheel, axle and brake boxes of the imported 4x4 against the collision filtering it uses, and the finding is recorded

### Notes
TODO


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
