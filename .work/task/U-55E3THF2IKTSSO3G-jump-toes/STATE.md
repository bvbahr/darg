---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - each jump toe's approach or landing box and the toe's first stretch of slope are one mesh
  - 'every new boundary between the mesh and a box or hull is a verified transition: measured with `test_a_wheel_rolls_over_every_shipped_crossing_as_it_is_known_to`''s method (the seamless twin, the seam, launch and flight read separately), and 9.233 m or more from the toe, or the task is not done'
---

# task/jump-toes

## Purpose
A wheel rolls from each jump toe's approach or landing box onto its ramp without a seam's stray

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-3NSJIC6VW45WEOI3 Verify a transition at each jump toe, where a wheel rolls from a lone approach or landing box onto a ramp

### Why
TODO: the need or problem, and who has it.

### Done-when
- each jump toe's approach or landing box and the toe's first stretch of slope are one mesh
- every new boundary between the mesh and a box or hull is a verified transition: measured with `test_a_wheel_rolls_over_every_shipped_crossing_as_it_is_known_to`'s method (the seamless twin, the seam, launch and flight read separately), and 9.233 m or more from the toe, or the task is not done

### Notes
The wheel rolled from `j1_approach` onto `j1_kicker`, from `j1_landing` onto `j1_downramp` and from `j2_approach` onto `j2_kicker` strays from the same wheel over a seamless mesh of the surface by 27.0, 27.0 and 54.5 mm in the seam. Where the course's wheel is thrown (both j1 toes) its rise in the launch step is 44.3 mm over the twin's; at `j2_approach` neither wheel leaves. Paving each approach box into a mesh together with the toe's first stretch of slope would weld the seam, where one hull for toe and approach would still end at its own edge against the next box. Partial paving only moves the box-to-mesh boundary, which is itself a crossing: the made apron's mesh onto hull strays 5.0 to 151.5 mm.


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
