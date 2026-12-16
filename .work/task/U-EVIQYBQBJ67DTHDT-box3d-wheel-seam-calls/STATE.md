---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - each call W asks for is bound, with a leaf-list entry in the layout probe where it brings a definition
  - b3MakeOffsetBoxHull, a cylinder hull, revolute/wheel joint limit and motor setters and getters, steering (joint frame/angle) calls, body linear and angular velocity get/set, and the friction mixing callback are bound in physics/box3d.pmr at the pinned revision
  - each binding that brings a struct or enum has a leaf-list entry in the layout proof, and physics/box3d.sh test passes
  - each bound call has a headless test exercising it through Box3D
---

# task/box3d-wheel-seam-calls

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-GWSAMYUH6QLSSO3Y Bind the further Box3D calls the wheel seam needs: steering, joint limits and motor getters, friction callback, cylinder hull, body velocities

### Why
TODO: the need or problem, and who has it.

### Done-when
- each call W asks for is bound, with a leaf-list entry in the layout probe where it brings a definition

### Notes
TODO


## Next
A Sonnet coder binds the calls on branch pomar-box3d-seam; W's first PR (#11) touches physics/binding_test.pmr, so merge origin/pomar once it lands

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
