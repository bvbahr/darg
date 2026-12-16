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
- The jumps' kickers (toes at 0.02) meet `j1_approach` and `j2_approach`, and `j1_downramp` meets `j1_landing`, each a lone box: box against hull, not mesh. `j2_landing` has no downramp, so no crossing. The kerbs, humps, ledges and hills stand on the base, a box.

The crossings that are there are box against hull, or hull against hull, at one height (`crossings::crossings`, 95 of
them, `test_a_wheel_rolls_over_every_shipped_crossing_as_it_is_known_to`). Left out as not same-height seams: a kerb's
face (a step up, a vertical wall) and the base onto the slabs (a 20 mm drop), whose step is the drop itself, not a
settle difference.

How a crossing is measured: against a seamless twin, the same wheel at the same step phase over one static mesh strip of
the surface's own heights, each stretch of the course's own material (concrete 1.0 and dirt 0.839 kept). The wheel is
matched to the twin 7 to 5 m before, and the 8 phases' worst is kept. A stray from a trajectory difference is told from
a seam's by the steps: the seam stray is the largest difference up to the first step either wheel is not on the ground
(a contact of it bearing); the stray from there on is the flight's, which is kept apart. Both runs record, at the last
step before the crossing, their speed and vertical velocity, and where each left the ground and touched down.

The 3 mm is DESIGN section 4's seam bound, which excludes slope transitions: here every crossing is the end of a slope,
so 3 mm is a yardstick for what the 4x4 will feel, not a failure of S3's own criterion.

The twin's own error, from controls with no seam:
- over plain ground the twin differs by 0.07 to 0.10 mm.
- over a crest that is one hull (`crossings::control_of`, ramp slopes 0.2 and 0.3636, either way) the twin differs by
  3.3 to 3.6 mm in the seam's phase (so a crest's 3 mm cannot be read finer than about 3.6 mm) and by 11.0 to 13.5 mm in
  flight. Both runs leave 16 to 18 mm apart (0.2 up: the hull at 0.353 m, the twin at 0.370 m, 13.03 and 13.05 m/s with
  2.437 and 2.441 m/s up) and touch down 0.3 m apart. At a crest the twin's flight is its own divergence, not a seam.

The crossings, worst of the 8 phases (seam stray, then flight after it, mm; "thrown": the course's wheel left the
ground and the twin's did not; "both": both left):
- jump toes: `j1_approach` onto `j1_kicker` 44.4, 44.0 thrown; `j1_downramp` onto `j1_landing` 44.4, 44.0 thrown; `j2_approach` onto `j2_kicker` 54.5, none, neither left
- `j1_table` onto `j1_downramp` (a crest): 44.4, 257.8 both, the course's wheel climbing 3.14 m/s one step past the crossing where the twin's does not
- humps onto the base: 44.4, 199.5 (h05), 168.2 (h10), 136.5 (h15), thrown, both sides alike
- causeway ramps onto the base: 44.4, 117.1 thrown (`cause_up`, `cause_down`)
- ledge ramps onto the base: 44.4, 48.5 thrown (05, rolled up); 29.9, none (20 and 40, rolled off)
- ledge ramps onto their tops (a crest): 42.4 to 44.4, 257.5 to 304.5 both
- hills onto the base, rolled up from the toe: 9.1 (g05), 20.4 (g10), 29.9 (g20), 41.4 (g30), 75.9 (g45), 99.6 (g60), 144.4 (g100), none in flight; rolled down onto the base from the far end: 44.4 thrown for g05, g10 and g20 (flight 184.0, 136.8, 48.6), 41.4 to 144.4 for g30 to g100
- side slopes `cross_g10`, `g20`, `g30`: 20.4, 29.9, 41.4 and 46.3, none in flight
- compound (the window holds the ridge's other foot, 0.5 m or 0.8 m away, so the stray is the profile's, not one foot's): `w1_ridge_01` and `w1_ridge_16` 57.8, 176.6 both; `w2_ridge_01` and `w2_ridge_12` 45.3, 27.9 both
The 44.4 mm is the same to 0.1 mm over slopes of 0.05 to 0.2. What is observed: the course's wheel settles 5.1 mm lower
on the box than the twin's on the mesh (0.38888 and 0.39389 m), and one step past the crossing gains about 3 m/s upward
where the twin's gains none (`j1_approach`: climb -0.12 to +3.14 m/s). Why is not isolated.

Not measured, 141 of the 190 ways, because the wheel's run needs 9.233 m (9 m approach and a step of 14 m/s at 60 Hz) of
one straight line before the crossing, and a stretch must be a line: 132 have a bend in that run (a ramp shorter than it,
as the 7 m slopes of `hill_g30`, or the kickers rolled off, or the ridges and humps close), 9 have a stretch of the
surface that is not a line between its bends, 0 have no ground. The method is not relaxed for them.

The method on a made course, two paved slabs (one mesh) and a flat hull of their top beside them, each 24 m long
(`test_a_wheel_rolling_between_a_mesh_and_a_hull_beside_it_is_felt`), a 0.375 m sphere at 14 m/s from 9 m before, the
settled height taken 7 to 5 m before on the shape rolled from, the stray within 1 m of the seam:
- mesh onto hull: settled 0.39392 m, strayed 6.0 mm
- hull onto mesh: settled 0.38882 m, strayed 59.6 mm
- the two baselines are 5.1 mm apart, as L-SJEBDN3QFM4VTTGN has it.
- Moving where the steps fall about the seam (8 phases over one step, measured once, not kept in the tests): mesh onto hull 5.0 to 151.5 mm, hull onto mesh 63.4 to 235.4 mm. Both ways are over 3 mm, and the hull-onto-mesh way is thrown as the old boxes' seams were.

## Harvest
- [ ] backlog: ramp toes onto lone approach and landing boxes (jump kickers, downramps; seam 44 to 54 mm): pave each approach box into a mesh together with the toe's first stretch of slope, rather than make toe and approach one hull, because a mesh welds its seams and a hull still ends at its own edge against the next box. Partial paving only moves the box-to-mesh boundary, which is itself a crossing (the made apron's mesh onto hull strays 5 to 151 mm): the task must verify that boundary with this test's method and keep it 9.233 m or more from the toe, or not be done
- [ ] backlog: ramps, hills, humps, ridges and side slopes onto the dirt base (seam 9 to 144 mm, 44.4 mm thrown at most): lay the ground under each profile and 9.233 m or more of the base either side as one mesh, so the wheel meets the base box only that far from the slope; every new boundary between the mesh and the base box must be a verified transition (this test's method), because moving a boundary is not removing it
- [ ] backlog: a ramp's top onto a platform box or a table onto a downramp (ledge tops, `j1_table`; seam 42 to 44 mm, then 257 to 304 mm in flight, a crest): build the ramp and its top as one hull or one mesh with the platform's first stretch, with a verified transition at each new boundary; the crest's twin differs by 3.6 mm and 13.5 mm in flight with no seam at all, so the verification of a crest compares with a seamless hull crest (`crossings::control_of`), not a mesh
- [ ] learning: observed, where a box or hull meets another shape at one height, a wheel at 14 m/s rolled over it strays from the same wheel over a mesh of the surface by 9.1 to 144.4 mm before it leaves the ground (44.4 mm where the course's wheel is thrown up, 9.1 to 144.4 mm where neither leaves), rolled up from a toe or down onto the base alike; and the made mesh-to-hull boundary 5.0 to 151.5 mm (6.0 mm at one phase) and hull-to-mesh 59.6 mm (63.4 to 235.4 mm over the phases). The wheel settles 5.1 mm lower on a box or hull than on a mesh; that this is the cause is not established
- [ ] learning: a twin of a crest by a mesh of its heights differs from a seamless hull crest by 3.3 to 3.6 mm before the wheel leaves the ground and 11 to 13.5 mm after, so past a crest a stray cannot be given to a seam, and a crest's seam stray under about 3.6 mm cannot be read with the 3 mm yardstick

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 the shipped course has no mesh-against-shape crossing; the method is kept as a test on a made one, felt both ways
- 2026-12-16 the shape-against-shape crossings measured against a seamless twin: 49 ways measured, all over 3 mm, listed as known failures
- 2026-12-16 after review: a control crest with no seam, flight told from seam stray by the steps, the twin keeps the course's materials, unmeasured ways counted by reason, the ridges' compound windows kept apart
