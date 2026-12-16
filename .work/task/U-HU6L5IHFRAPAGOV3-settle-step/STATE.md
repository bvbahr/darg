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
Lead's judgement of the findings and which backlog remedies to take; the PR is a draft.

## Evidence
The shipped course has no place where a paved region meets a box or hull at its own height
(`test_no_shipped_paved_slab_meets_a_shape_of_its_own_at_its_height`, `probes::abutments`):
- Its three regions (the straight, the pad, the rollover run) are at top 0.02 m. Their neighbours are the dirt base (top 0.0, a 20 mm drop, not a shared height) and the rollover's rails (top 0.25, a wall).
- A box not turned and level with a slab is paved into its region, so only a hull, a turned box or a box over 0.1 m high can abut one.
- The jumps' kickers and downramps (toes at 0.02) meet `j1_approach`, `j1_landing`, `j2_approach` and `j2_landing`, each a lone box: box against hull, not mesh. The kerbs, humps, ledges and hills stand on the base, a box.

The crossings that are there are box against hull, or hull against hull, at one height (`crossings::crossings`, 95 of
them, `test_a_wheel_rolls_over_every_shipped_crossing_as_it_is_known_to`). Each is measured against a seamless twin: the
same wheel at the same phase over one static mesh strip of the surface's own heights, so slopes and crests are in both
and only the seam differs. The wheel is matched to the twin 7 to 5 m before (a lead of 5 m or more of straight ground is
needed, else the way is not measured), and the stray is the greatest deviation within 1 m of the crossing. The twin
over plain ground, no crossing, differs by 0.07 to 0.10 mm. Worst of the 8 phases, in mm, every one of the 49 ways
measured is over the 3 mm bound, none within:
- jump toes (`j1_approach`>`j1_kicker`, `j2_approach`>`j2_kicker`, `j1_downramp`>`j1_landing`): 44.4, 54.5, 44.4
- `j1_table`>`j1_downramp` (a crest, rolled on): 257.8
- humps onto the base: 199.5 (h05), 168.2 (h10), 136.5 (h15), both sides alike
- ridges' outer feet onto the base: w1 176.6, w2 45.3; the inner feet have no 5 m lead
- causeway ramps onto the base: `cause_up` 117.1, `cause_down` 117.1
- ledge ramps onto the base: 48.5 (05, rolled up), 29.9 (20 and 40, rolled off)
- ledge ramps onto their tops: 257.5 to 304.5
- hills' toes and ends onto the base: 9.1 (g05 up), 20.4 (g10 up), 29.9 (g20 up), 41.4 (g30), 75.9 (g45), 99.6 (g60), 144.4 (g100); rolled the other way 48.6 to 184.1
- side slopes `cross_g10`/`g20`/`g30`: 20.4, 29.9, 46.3
The other 141 of the 190 ways have no 5 m straight lead (a kicker rolled off it, the ridges close together, the short
ramps) and are not measured: the method is not relaxed for them. Left out as not same-height seams: a kerb's face (a
step up, a vertical wall) and the base onto the slabs (a 20 mm drop), whose step is the drop itself, not a settle
difference.

The method on a made course, two paved slabs (one mesh) and a flat hull of their top beside them, each 24 m long
(`test_a_wheel_rolling_between_a_mesh_and_a_hull_beside_it_is_felt`), a 0.375 m sphere at 14 m/s from 9 m before, the
settled height taken 7 to 5 m before on the shape rolled from, the stray within 1 m of the seam:
- mesh onto hull: settled 0.39392 m, strayed 6.0 mm
- hull onto mesh: settled 0.38882 m, strayed 59.6 mm
- the two baselines are 5.1 mm apart, as L-SJEBDN3QFM4VTTGN has it.
- Moving where the steps fall about the seam (8 phases over one step, measured once, not kept in the tests): mesh onto hull 5.0 to 151.5 mm, hull onto mesh 63.4 to 235.4 mm. Both ways are over 3 mm, and the hull-onto-mesh way is thrown as the old boxes' seams were.

## Harvest
- [ ] backlog: ramp toes onto lone approach and landing boxes (jump kickers, downramps; 44 to 54 mm): pave each approach box into a mesh together with the toe's first stretch of slope, not one hull of toe and approach, because a mesh welds across the join while a hull still ends at its own edge against the next box, which only moves the seam
- [ ] backlog: ramps, hills, humps, ridges and side slopes onto the dirt base (9 to 199 mm): lay the ground under and around each profile as one mesh with the profile's first and last 5 m of slope, so the wheel meets the base box only 5 m from the slope; a hull of the profile and the flat would move the seam, not remove it
- [ ] backlog: a ramp's top onto a platform box or a table onto a downramp (ledge tops, `j1_table`; 257 to 304 mm, a crest): build the ramp and the top as one mesh or one hull so the crest is a shape of its own, not two shapes meeting at one height
- [ ] learning: a wheel at 14 m/s is thrown 60 to 235 mm where a mesh meets a box or hull at one top, because it settles 5 mm lower on the box and meets the other's edge as a step

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 the shipped course has no mesh-against-shape crossing; the method is kept as a test on a made one, felt both ways
- 2026-12-16 the shape-against-shape crossings measured against a seamless twin: 49 ways measured, all over 3 mm, listed as known failures
