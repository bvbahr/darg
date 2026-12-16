---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - a steered, a leaning and a kerb-crossing scenario measured for both shapes on the wheel_contact rig
  - On the wheel contact rig (physics/wheel_contact_test.pmr), the sphere and the capsule are each measured steered, leaning and crossing a kerb, with the figures that tell them apart (contact count and position, lateral force, swing, unloaded steps) in one table, every figure measured, none typed
  - Each scenario's geometry and inputs are stated from the rig's own spec, and a finding is a Harvest line for W's wheel contact shape decision
  - The pull request into pomar is merged after an astra review
---

# task/capsule-vs-sphere

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-JETGA72UN3PLAQKL Measure the capsule against the sphere where they differ: steered, leaning, kerbs and seams

### Why
Flat ground cannot tell a sphere from a capsule: a sphere touches at a point and a capsule along a line, which differ when the wheel is steered, leans, is loaded sideways or meets a kerb or a seam. The choice of a round wheel needs that measured before it is final.

### Done-when
- a steered, a leaning and a kerb-crossing scenario measured for both shapes on the wheel_contact rig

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
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
