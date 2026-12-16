---
phase: finalize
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
matched to the twin 7 to 5 m before. A pace is the wheel's position and velocity at the start of a step with the contacts
that step found (Box3D finds contacts before it moves bodies, physics/box3d/docs/simulation.md:1936), so a step is
counted as bearing only by the contacts it started from. The difference to the twin within 1 m of the crossing is
split at each run's own departure (its first pace with no contact; the step before it launched it): the seam is the
height difference up to the first departure of either run, the flight the height difference from there on, and the
launch is the course's wheel's own rise in the step that launched it less the twin's rise over the same stretch (a
ramp takes a wheel up as it goes). Each of the three maxima over the 8 phases is kept with its own phase, both runs' speed and vertical velocity, and where each left the ground and touched
down. The way is given by the shape the wheel rolls from and the one it rolls onto, derived from the coordinates and the
sign (`crossings::passage`), not from the order the finder found the two shapes in.

The 3 mm is DESIGN section 4's seam bound, which excludes slope transitions: here every crossing is the end of a slope,
so 3 mm is a yardstick for what the 4x4 will feel, not a failure of S3's own criterion.

The twin's own error, from controls with no seam (`crossings::control_of`, a crest that is one hull, ramp slopes 0.2 and
0.3636, either way; the test requires both wheels to leave in all 8 phases of each):
- over plain ground the twin differs by 0.07 to 0.10 mm.
- over a control crest the twin differs by 0.09 to 0.20 mm in the seam's steps, its launch is 3.1 to 3.5 mm and its
  flight 11.0 to 13.5 mm. A crest way is a seam failure only where the wheel is thrown or its seam stray is over both
  3 mm and the control's 0.20 mm; its launch and flight are the runs' own.

The crossings, worst of the 8 phases, each maximum its own phase (seam, launch step, flight, mm). "Thrown": the course's
wheel left the ground and the twin's did not. Each is named by the shape the wheel rolls from, then onto:
- jump toes, rolled from the approach or landing box onto the ramp: `j1_approach` onto `j1_kicker` 27.0, 44.3, 44.4 thrown; `j1_landing` onto `j1_downramp` 27.0, 44.3, 44.4 thrown; `j2_approach` onto `j2_kicker` 54.5, none, none (neither left)
- `j1_table` onto `j1_downramp` (a crest): 0.09, 44.3, 257.8 both left: no seam stray, a launch of 44.3 mm
- the base onto the humps (`hump_h05`, `h10`, `h15`, both ends, climbing only): 0.1 to 11.4, 44.3, 199.5 / 168.2 / 136.5 thrown
- the base onto the causeway ramps `cause_up` and `cause_down`: 28.2, 44.3, 117.1 thrown
- the base onto `ledge_05_ramp`: 37.1, 44.3, 48.5 thrown; `ledge_20_ramp` and `ledge_40_ramp` onto the base: 29.9, none
- ledge tops onto ramps and ramps onto tops (crests): seam 0.07 to 0.16, launch 42.3 to 44.4, flight 257.5 to 304.5, both left
- the base onto the hills, climbing (`hill_g05` 0.1, g10 11.2, g20 37.1, g30 41.4, g45 75.9, g60 99.6, g100 144.4) and the hills onto the base (g05 9.1, g10 20.4, g20 29.9): g05, g10 and g20 climbing (the base onto the hill) also have a launch of 44.3 and a flight of 184.0, 136.8, 48.6, thrown; g30 to g100 are none, none
- side slopes onto the base (`cross_g10` 20.4, `g20` 29.9) and the base onto `cross_g30` (41.4) and back (46.3): none in launch or flight
- compound (the window holds the ridge's other foot, 0.5 m or 0.8 m away, so the stray is the profile's, not one foot's): the base onto `w1_ridge_01` and `w1_ridge_16` seam 0.5, launch 57.7, flight 176.6 both; `w2_ridge_01` and `w2_ridge_12` 45.3, 7.9, 31.1 both
The launch of the thrown ways (the jump toes `j1`, humps, causeway ramps, ledge 05 and hills g05 to g20 climbing) is
44.31 to 44.37 mm over slopes of 0.05 to 0.2; the 0.2-slope ledge crests rolled up (`ledge_20_ramp`, `ledge_40_ramp`
onto their tops) read 42.3 mm, outside that. It is measured as the course's wheel's rise in its launch step. The
measured example behind the 85%: at `j1_table` the course's wheel rises 44.35 mm in the step (the twin's over the same
stretch 0.0005 mm) and is at 3.14 m/s up at the end of it. A full step at 3.14 m/s is 52 mm, so 44.35 mm is 85% of it (a mean of 2.66 m/s over the step); 3.14 m/s is near the
sim's contact push-out speed (`contact.speed` 3.0 in `content/world_settings.json`, Box3D's `contact_speed`), which
fits a push-out of the wheel out of the next shape at about that speed. That is a fit, not isolated. What is observed,
of the launch, before and not in it: the course's wheel settles 5.1 mm lower on the box than the twin's on the mesh (0.38888
and 0.39389 m), and the steps before the launch step have their own seam stray (`j1_approach` 27.0 mm, where the wheel is
already rising while it still bears).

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
- [x] backlog (B-3NSJIC6VW45WEOI3): ramp toes rolled from lone approach and landing boxes onto the ramps (`j1_approach` onto `j1_kicker`, `j1_landing` onto `j1_downramp`, `j2_approach` onto `j2_kicker`; seam 27 to 54 mm, and a launch of 44.3 mm where the wheel is thrown, at j1): pave each approach box into a mesh together with the toe's first stretch of slope, rather than make toe and approach one hull, because a mesh welds its seams and a hull still ends at its own edge against the next box. Partial paving only moves the box-to-mesh boundary, which is itself a crossing (the made apron's mesh onto hull strays 5 to 151 mm): the task must verify that boundary with this test's method and keep it 9.233 m or more from the toe, or not be done
- [x] backlog (B-ARKDJTATGNF7ZSHR): ramps, hills, humps, ridges and side slopes onto the dirt base (measured: the base onto the humps, causeway ramps and ledge 05 ramp, climbing, and the hills g05 to g20 both ways, g30 to g100 climbing only; seam 9 to 144 mm where neither wheel left, a launch of 44.3 mm where the course's wheel is thrown): lay the ground under each profile and 9.233 m or more of the base either side as one mesh, so the wheel meets the base box only that far from the slope; every new boundary between the mesh and the base box must be a verified transition (this test's method), because moving a boundary is not removing it
- [x] backlog (B-PLNZYRJDBYXBXP5I): a ramp's top onto a platform box or a table onto a downramp (ledge tops, `j1_table`; no seam stray, a launch of 42 to 44 mm, then 257 to 304 mm in flight, a crest): build the ramp and its top as one hull or one mesh with the platform's first stretch, with a verified transition at each new boundary; the crest's twin differs by 3.5 mm in the launch and 13.5 mm in flight with no seam at all, so the verification of a crest compares with a seamless hull crest (`crossings::control_of`), not a mesh
- [x] learning (L-E66E7O6X4RVD5J4D): observed, where a box or hull meets another shape at one height, a wheel at 14 m/s rolled over it strays from the same wheel over a mesh of the surface by 9.1 to 144.4 mm in the ways where neither wheel leaves the ground (the jump toe `j2_approach`, ledge 20 and 40 ramps onto the base, the hills g05 to g20 onto the base and g30 to g100 climbing, the side slopes); where the course's wheel is thrown, its rise in the launch step is 44.3 mm over the twin's (85% of a step at its 3.14 m/s, near the sim's contact speed of 3.0: a fit, not isolated), at the jump toes `j1`, the humps and causeway ramps, ledge 05 and hills g05 to g20 climbing from the base; the humps and g30 and up were measured climbing only; and the made mesh-to-hull boundary 5.0 to 151.5 mm (6.0 mm at one phase) and hull-to-mesh 59.6 mm (63.4 to 235.4 mm over the phases). The wheel settles 5.1 mm lower on a box or hull than on a mesh; that this is the cause is not established
- [x] learning (L-N46APD5NVERKLDQK): a twin of a crest by a mesh of its heights differs from a seamless hull crest by 0.09 to 0.20 mm before the wheel leaves the ground, 3.1 to 3.5 mm in the launch (its rise over the twin's) and 11 to 13.5 mm in flight, so past a crest a stray cannot be given to a seam, and a crest's launch under about 3.5 mm cannot be read with the 3 mm yardstick

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 the shipped course has no mesh-against-shape crossing; the method is kept as a test on a made one, felt both ways
- 2026-12-16 the shape-against-shape crossings measured against a seamless twin: 49 ways measured, all over 3 mm, listed as known failures
- 2026-12-16 after review: a control crest with no seam, flight told from seam stray by the steps, the twin keeps the course's materials, unmeasured ways counted by reason, the ridges' compound windows kept apart
- 2026-12-16 after re-review: a pace is the start of its step with that step's contacts, so the launch step has its own figure (44.4 mm, no longer a seam height); crest ways are attributed against the control; each maximum keeps its own phase; ways named by the shape rolled from and onto
- 2026-12-16 after re-review 2: the launch is the wheel's rise in its own launch step less the twin's over the same stretch, split at each run's own departure; the control must leave in all 8 phases; the Harvest names the measured directions
- 2026-12-16 phase execute → finalize
