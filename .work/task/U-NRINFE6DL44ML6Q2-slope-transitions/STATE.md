---
phase: execute
awaiting: owner
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the ground under each profile and 9.233 m or more of the base either side is one mesh, so the wheel meets the base box only that far from the slope
  - 'every new boundary between the mesh and the base box is a verified transition: measured with the crossings test''s method, because moving a boundary is not removing it'
---

# task/slope-transitions

## Purpose
Make the ground under each hill, hump, ramp and slope that meets the dirt base one mesh with the base nearby, and verify every new boundary

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-ARKDJTATGNF7ZSHR Verify a transition at each hill, hump, ramp and slope that meets the dirt base

### Why
TODO: the need or problem, and who has it.

### Done-when
- the ground under each profile and 9.233 m or more of the base either side is one mesh, so the wheel meets the base box only that far from the slope
- every new boundary between the mesh and the base box is a verified transition: measured with the crossings test's method, because moving a boundary is not removing it

### Notes
Measured: the base onto the humps, causeway ramps and `ledge_05_ramp`, climbing only; the hills g05 to g20 both ways and g30 to g100 climbing only; the ledge 20 and 40 ramps onto the base; the side slopes `cross_g10` and `cross_g20` onto the base only and `cross_g30` both ways; the ridges only as a compound (both feet in the window). Where neither wheel leaves, the seam stray is 9.1 to 144.4 mm; where the course's wheel is thrown its rise in the launch step is 44.3 mm over the twin's. Ways not measured (132 for a bend in the wheel's run, 9 for an uneven stretch) are not shown fine by this.


## Next
Held for the owner's scope calls on drive-calls/pomar-slope-scope.ask.json (washboards, cross slopes, course layout, unverified edges, base-to-mesh throw); the work so far is on task/slope-transitions (6ed4f750)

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
