---
phase: finalize
parent: U-4I7722ARMW3ULA7G
owner:
  - agent (Opus coder)
  - lead review
created: 2026-12-16
success_criteria:
  - Each paved region of the shipped course is built as one conforming Box3D mesh (shared vertices, T-junctions cut) with a surface per triangle, and a decision superseding D-DD5YX23AM4W3IDTS records it (the owner approved the supersede on drive-calls/pomar-s3-ground)
  - Every one of the course's 23 seams is crossed by the rolling wheel-sized sphere within 3 mm; the three narrow-lane seams take their baseline from a flat seamless slab of the same material
  - Start checks, census, friction probes and the drawing still pass on the shipped course (tests, tools/smoke and a captured frame compared with the one before)
  - The pull request into pomar is merged after an astra review
---

# task/seam-mesh

## Purpose
Butted boxes throw a wheel at 20 of the course's seams; one conforming mesh per paved region removes the internal
edges, so the seam criterion of DESIGN section 4 can pass without relaxing it.

## Scope
In: the build of the paved regions as meshes, the binding's reads of a built mesh, the census, start checks, queries
and probes on the mesh, the seam test on all 23 seams (the lane seams baselined on a seamless slab), the decision
superseding D-DD5YX23AM4W3IDTS.
Out: the drawing (stays drawn from the content's points), content changes, hull or ground-layer meshing beyond what
the seams join.

## Context & constraints
The spike (sim/mesh_slabs, sim/probes_test) showed a welded mesh carries the ball within 0.04 mm where two boxes
throw it 261 mm, and that an uncut T-junction throws it as boxes do. Box3D mesh triangles are one-sided, reordered by
the tree, and collide with static bodies only. The world arena is sized ahead by course_build::world_bytes.

## Next
- push the review fixes and the astra re-review of the draft pull request

## Evidence
- Paving: the shipped course builds as 3 paved regions (straight, pad, rollover run), each one mesh, every triangle kept (world_files_test, within course_build::world_bytes); census, start checks, friction sliders and the per-slab drawing check pass on it (tools/pomar test src: 574 passed, 0 failed).
- Seams, all 23 within 3 mm (world_files_test, mm strayed), every wheel put down 9 m before its seam: runup>lane_dry 0.041, runup>lane_wet 0.052, runup>lane_loose 0.049, runup>lane_ice 0.041, lane_wet>lane_dry 0.062, gravel_trap>lane_dry 0.038, lane_wet>lane_loose 0.060, gravel_trap>lane_wet 0.038, lane_loose>lane_ice 0.062, gravel_trap>lane_loose 0.041, gravel_trap>lane_ice 0.044, pad_west>pad_wet 0.037, pad_wet>pad_east_a 0.044, pad_east_south>pad_east_a 0.041, pad_ice>pad_east_a 0.037, pad_east_north>pad_east_a 0.042, pad_east_south>pad_ice 0.038, pad_east_south>pad_east_b 0.043, pad_east_north>pad_ice 0.038, pad_ice>pad_east_b 0.035, pad_east_north>pad_east_b 0.038, roll_ice>roll_leadin 0.043, roll_ice>roll_runout 0.041; worst 0.062 mm.
- Baseline clearance: 20 seams settle the wheel on the course over a stretch 5 m or more from every other seam, parallel ones included (probes::lead_in picks the side that gives it); the four lane-to-trap seams are rolled from the gravel trap for it (5.83 m clear, against 3 m along a lane's middle).
- Lane seams: a 6 m lane leaves no 9 m run, so the wheel is rolled from the lane beyond (probes::lead_in turns the seam round when that side has the run), over a paved seam 6 m before the measured one, and baselined on a seamless paved slab of the off lane's material; on the 20 other seams that slab's baseline is within 0.01 mm of the course's own (asserted within 0.1 mm). Counterfactual: lane_dry put back as a box of its own throws the wheel crossing lane_wet>lane_dry 6.12 mm, over 3 mm, so the test fails (world_files_test); the throw is the ball settling about 5 mm lower on a box, the slop difference below.
- Region membership: one predicate (paving::pavable, both slabs) sizes and builds, so regions do not depend on element order; an exact-budget course of 8 crosses, each a drivable slab under four slabs just too high, paves in an arena of exactly paving_bytes in both orders, as one region (paving_test; with the old one-sided test it overflows, 528 bytes, and splits into 9).
- Region height: a region's tops must lie within 0.001 m; a staircase of five slabs 0.9 mm apart is refused in both orders, naming the lowest slab's file and the highest, 3.6 mm higher (paving_test).
- Outline: two slabs meet where their sides coincide within 0.001 m over an interval, so a U whose arms stand 5 mm apart is walled along the gap; an upright wall is cut at the bottom of each slab it meets, so slabs of 1 m and 2 m depth side by side leave no T-junction (paving_test: every mesh checked for a vertex inside another triangle's edge).
- Lines: a region's slab edges within 0.001 m of each other along an axis that also run to within 0.001 m of each other along the other, and so on through shared corners, are laid on one line, at the middle of the furthest two, so slabs meeting at a point share one corner whatever their order; edges that meet nothing stay where they are: three tabs off one spine, free ends at 0, 0.8 and 1.6 mm and metres apart, are paved with every free end in place and none refused, with the third tab or without it, in both orders (paving_test); a refusal prints its spread to the micrometre (1.040 mm, not 1.0); edges are joined again on the lines laid until no more join, so a line laid within 1 mm of another edge takes it in: a U whose arms stand 1.2 mm apart, with the west arm continued 0.8 mm east, is refused in both orders, 1.200 mm, naming the arms, where one pass laid the west line 0.8 mm from the east arm's edge (paving_test, shown failing with one pass); four slabs meeting with their edges spread 0.9 mm weld to one vertex at x 0.45 mm in both orders, in the mesh read back from Box3D (probes_test; without the line, at the first slab's corner, which fails it), and spread 1.6 mm they are refused in both orders naming the slabs at either end (paving_test).
- Joins: every one of the 23 shipped seams is joined along its whole shared edge in the mesh read back from Box3D, by top edges of the two slabs between the same welded vertices, wound one each way (world_files_test, probes::unjoined); an edge past the far slab's corner, which only one slab has, is found unjoined from the corner (probes_test).
- Start check: a start overlapping a paved region names the slab its envelope overlaps (separating axes), not the nearest one; a start between two slabs overlapping only the further is named so (course_build_test).
- Drawing unchanged: tools/capture of home and the three starts before, after, and after each round of review fixes (in $DARG_BUILD: U-XU6W6FQX4RFZOS2E-frames-before, -frames-after, -frames-after2, -frames-after3, -frames-after4) are byte-identical in all 16 stills, the clips, the contact sheet and the frames.tsv pose logs; tools/smoke passes; physics/box3d.sh test 83 passed.
- Counterfactual kept: two butted boxes still throw the ball 57.5 mm at phase 0 and 261 mm worst over 48 phases; the same slabs paved by the course 0.036 mm, and a sweep of paved like and unlike widths 0.037 mm worst (probes_test).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: D-BI2B7SFTJORIACPV, each paved region one Box3D mesh, superseding D-DD5YX23AM4W3IDTS
- [x] learning (L-SJEBDN3QFM4VTTGN): a wheel-sized sphere settles 5.1 mm lower on a Box3D box (0.3888 m) than on a mesh triangle (0.3939 m) at one top, about Box3D's linear slop; a baseline or a ride height taken on one does not hold on the other
- [x] learning (L-F23N7I6A7J23ZLT3): b3CreateMesh drops a triangle its weld collapses without counting it in degenerateCount, so a built mesh is checked by its triangle_count against the triangles given
- [x] backlog (B-YNJPCIUK34RZ67T7): where a paved region meets a box or hull at its own height (a ramp's toe on a slab), a wheel may feel the 5 mm settle difference; measure it at the ramp toes and kerbs

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 the binding mirrors b3MeshData whole and reads a built mesh's vertices, triangles and material indices (physics/box3d.sh test: 83 passed)
- 2026-12-16 each paved region is one mesh (sim/paving), the 23 seams pass within 0.082 mm, the lane seams baselined on a seamless paved slab, the drawing pixel-identical; D-BI2B7SFTJORIACPV supersedes D-DD5YX23AM4W3IDTS
- 2026-12-16 astra review fixes: one membership predicate, tops within 1 mm, coincident-edge outline with walls cut, lane seams rolled from 9 m (worst 0.062 mm) with a put-back counterfactual, the overlapped slab named, active citations moved to D-BI2B7SFTJORIACPV
- 2026-12-16 astra re-review 2 fixes: slab edges laid on one line per region (spread over 1 mm refused), every shipped seam asserted joined in the built mesh, the lane-to-trap seams rolled from the trap for a 5 m clear baseline
- 2026-12-16 astra re-review 3 fixes: only edges that meet are laid on one line, so free ends near another's line stay and are not refused; refusals print spreads to the micrometre
- 2026-12-16 astra re-review 4 fix: edges joined again on the lines laid until none join, so no two edges end within 1 mm on different lines; rebased onto pomar
- 2026-12-16 phase execute → finalize
