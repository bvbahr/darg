---
phase: execute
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
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Claims, with what would disprove each (written before the mutation; the bounds are not taken from a result). C1: crossings::boundaries finds each open flat edge of a paved mesh that has a box of the course's own at the mesh's height beside it, so the 182 crossings (CROSSING_COUNT) hold them: disproved if CROSSING_COUNT changes when a slope's ground slab is removed from the content. C2: a wheel rolled over each such boundary, each way it has a line, strays from the seamless twin by at most FELT_WITHIN (3 mm, DESIGN section 4's seam bound, not mine) and is not thrown, else the way is a listed known failure: disproved by a NEW seam in the test's own differences() for a way not listed, or a GONE for one listed that passes. C3 (why the base stays under the ground each slope is paved with): over the base box the mesh's edge with the base is no larger than the mesh and box differ by in how high a wheel rides, RIDES_HIGHER 5.1 mm (L-SJEBDN3QFM4VTTGN): so a wheel is thrown rolling onto the mesh from the base (it rides that much higher) and falls rolling off it, and with no box under the mesh the stray rolling off is the 5.1 mm over FELT_WITHIN. Disproved if a hill's ground with the base cut from under it (3 mm clear of its edge, so paving does not weld the box) does not stray a wheel rolling off it by more than FELT_WITHIN.
- Measured (crossings_test, shipped 240 Hz x 8 and control 60 Hz x 4). Old build, slope toes on the base: seam 9 to 144 mm at 60 Hz (3 mm at 240 Hz), launch up to 44 mm, flight up to 184 mm. New build, each slope welded to its 10 m ground patch: toe seams 0.002 to 0.46 mm at the shipped rate. New mesh/base edges (59 listed in KNOWN_SEAM): rolling off the mesh onto the base seam 0.17 to 0.19 mm, not thrown; rolling from the base onto the mesh seam 0.07 to 1.0 mm but thrown, launch step 5.4 to 9.7 mm, flight 62 to 163 mm, which is the 5.1 mm RIDES_HIGHER of L-SJEBDN3QFM4VTTGN: the launch fell from 44 mm to about 5 to 10 mm, moved not removed. Control rate: 8 ramp-toe ways stay known seams (5.9 mm g05, 16.7 mm g10, 26.6 mm g20 and ledges; 29.9 mm in the old build) because the base box stays under the patch; they are in FIXED_BY_THE_FINER_STEP. Mutation for C3 (leaving a patch is seamless because the coincident base box stays under it): base carved into pieces leaving hill_g10's ground with a 1 mm clear margin and no box under it; derivation: a wheel rides 5.1 mm higher on a mesh than on a box (RIDES_HIGHER), over FELT_WITHIN 3 mm. Result: the intended assertion failed ('35 ways are not as they are known to be' shipped, 39 control; NEW seam hill_g10_fore>base@-64.0- etc., launch step about 5.7 mm, flight 74 mm), not the build; content restored, 2 passed 0 failed. Not paved: cross slopes (turned, paving carries only unturned ramps) and washboards w1/w2 (a 64 or 48 slab region costs 10 to 13 s per way to measure against a 10 s test timeout). Columns closer than 2 x 9.233 m: causeway and ledges 5 m apart laterally (base>cause_fore@-102.0+ 6.56 mm, a ledge patch edge in its lead); hill columns 4 m; ledge gaps 6 m; humps merged by fills. Ledge fore patches 2 to 4 are 6 m; the last ledge top ends in a cliff. Suite: 971 passed, 0 failed; check and smoke pass.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: patches overlay the base box (equal tops) rather than carving it; carving makes each exit a mesh/box edge that throws 5 mm. washboards and cross slopes stay unpaved, owner to judge.
- [ ] learning (correctness): the seamless twin follows real heights, so a pure height step shows as Bent/Uneven with no line, not as a seam; the seam criterion sees only ride and contact differences.
- [ ] learning (correctness): the edge from base box onto a mesh throws a wheel 5 to 10 mm (5.1 mm RIDES_HIGHER); the welded slope toe removes the 44 mm launch but moves a smaller one to the patch edge.
- [ ] learning (performance): measuring a crossing grows steeply with paved region size (64 slabs about 13 s a way); cause not found, perf is not allowed on this host.
- [ ] learning (toolchain): a paved shape skips no solidity check as long as pieces are 0.2 m thick; thin paved ridges would need check_solid to skip paved shapes (patch kept in scratch part.diff, not committed).
- [ ] backlog: pave the washboards or speed up the crossing measurement; pave the cross slopes by letting paving rise along x; remove the base-to-mesh edge throw; the course edge and the 5 m column spacing are findings.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 slopes, humps, causeway and ledges are paved with 10 m patches; boundaries() in sim/crossings measures every mesh/base edge; lists re-baselined; 971 tests pass
