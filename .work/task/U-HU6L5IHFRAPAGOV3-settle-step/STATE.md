---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - the step a wheel feels at each ramp toe and kerb of the shipped course is measured
  - each step is within the 3 mm seam bound, or there is a task to remove it
---

# task/settle-step

## Purpose
The 4x4 drives the course's ramps and kerbs next (S4), and a wheel settles 5 mm lower on a box or hull than on the mesh (L-SJEBDN3QFM4VTTGN): this unit finds out whether any place on the course shows that step.

## Scope
In: finding the places where a paved region meets a box or hull at its own height, measuring the step there, and keeping both as tests.
Out: any remedy.

## Context & constraints
The seams between slabs are joined in one mesh and roll within 3 mm (D-BI2B7SFTJORIACPV). The bound is DESIGN's seam criterion, not a measured figure.

### Origin
Promoted from backlog: B-YNJPCIUK34RZ67T7 Measure the box-against-mesh settle step at ramp toes and kerbs

### Why
A step the wheel feels at a toe throws it, which the 4x4's tests of the ramps would read as the vehicle's fault.

### Done-when
- the step a wheel feels at each ramp toe and kerb of the shipped course is measured
- each step is within the 3 mm seam bound, or there is a task to remove it

### Notes
Where a paved region meets a box or a hull at its own height, such as a ramp's toe on a slab, a wheel may feel the 5 mm difference in where it settles between a box and a mesh. Measure the step a wheel feels at the ramp toes and kerbs of the shipped course.


## Next
Lead's judgement of the findings; the PR is a draft.

## Evidence
The shipped course has no place where a paved region meets a box or hull at its own height
(`test_no_shipped_paved_slab_meets_a_shape_of_its_own_at_its_height`, `probes::abutments`):
- Its three regions (the straight, the pad, the rollover run) are at top 0.02 m. Their neighbours are the dirt base (top 0.0, a 20 mm drop, not a shared height) and the rollover's rails (top 0.25, a wall).
- A box not turned and level with a slab is paved into its region, so only a hull, a turned box or a box over 0.1 m high can abut one.
- The jumps' kickers and downramps (toes at 0.02) meet `j1_approach`, `j1_landing`, `j2_approach` and `j2_landing`, each a lone box: box against hull, not mesh. The kerbs, humps, ledges and hills stand on the base, a box.
- Where each baseline could be taken 5 m clear is moot: there is no crossing to roll.

The method on a made course, two paved slabs (one mesh) and a flat hull of their top beside them, each 24 m long
(`test_a_wheel_rolling_between_a_mesh_and_a_hull_beside_it_is_felt`), a 0.375 m sphere at 14 m/s from 9 m before, the
settled height taken 7 to 5 m before on the shape rolled from, the stray within 1 m of the seam:
- mesh onto hull: settled 0.39392 m, strayed 6.0 mm
- hull onto mesh: settled 0.38882 m, strayed 59.6 mm
- the two baselines are 5.1 mm apart, as L-SJEBDN3QFM4VTTGN has it.
- Moving where the steps fall about the seam (8 phases over one step, measured once, not kept in the tests): mesh onto hull 5.0 to 151.5 mm, hull onto mesh 63.4 to 235.4 mm. Both ways are over 3 mm, and the hull-onto-mesh way is thrown as the old boxes' seams were.

## Harvest
- [ ] backlog: when the course puts a ramp toe or kerb against a paved slab at its own height, pave the toe's first stretch into the mesh (a slab of the slope as a triangle fan of the region) or lay a box under the slab's edge so one kind of shape meets the wheel; the made crossing strays 6 to 235 mm, so the first such place needs it before S4 drives it
- [ ] learning: a wheel at 14 m/s is thrown 60 to 235 mm where a mesh meets a box or hull at one top, because it settles 5 mm lower on the box and meets the other's edge as a step

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 the shipped course has no mesh-against-shape crossing; the method is kept as a test on a made one, felt both ways
