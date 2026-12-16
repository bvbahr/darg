---
phase: execute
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
- push, the draft pull request into pomar, and its astra review

## Evidence
- Paving: the shipped course builds as 3 paved regions (straight, pad, rollover run), each one mesh, every triangle kept (world_files_test, within course_build::world_bytes); census, start checks, friction sliders and the per-slab drawing check pass on it (tools/pomar test src: 563 passed, 0 failed).
- Seams, all 23 within 3 mm (world_files_test, mm strayed): runup>lane_dry 0.041, runup>lane_wet 0.052, runup>lane_loose 0.049, runup>lane_ice 0.041, lane_dry>lane_wet 0.081, lane_dry>gravel_trap 0.042, lane_wet>lane_loose 0.082, lane_wet>gravel_trap 0.042, lane_loose>lane_ice 0.080, lane_loose>gravel_trap 0.042, lane_ice>gravel_trap 0.042, pad_west>pad_wet 0.037, pad_wet>pad_east_a 0.044, pad_east_south>pad_east_a 0.041, pad_ice>pad_east_a 0.037, pad_east_north>pad_east_a 0.042, pad_east_south>pad_ice 0.038, pad_east_south>pad_east_b 0.043, pad_east_north>pad_ice 0.038, pad_ice>pad_east_b 0.035, pad_east_north>pad_east_b 0.038, roll_ice>roll_leadin 0.043, roll_ice>roll_runout 0.041; worst 0.082 mm.
- Lane baselines: the three lane seams take theirs on a seamless paved slab of the off lane's material; on the 20 other seams that slab's baseline is within 0.01 mm of the course's own (asserted within 0.1 mm).
- Drawing unchanged: tools/capture of home and the three starts before and after (in $DARG_BUILD, U-XU6W6FQX4RFZOS2E-frames-before and -frames-after) are pixel-identical in all 16 stills and the contact sheet, and their frames.tsv pose logs identical; tools/smoke passes.
- Counterfactual kept: two butted boxes still throw the ball 57.5 mm at phase 0 and 261 mm worst over 48 phases; the same slabs paved by the course 0.036 mm, and a sweep of paved like and unlike widths 0.037 mm worst (probes_test).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: D-BI2B7SFTJORIACPV, each paved region one Box3D mesh, superseding D-DD5YX23AM4W3IDTS
- [ ] learning: a wheel-sized sphere settles 5.1 mm lower on a Box3D box (0.3888 m) than on a mesh triangle (0.3939 m) at one top, about Box3D's linear slop; a baseline or a ride height taken on one does not hold on the other
- [ ] learning: b3CreateMesh drops a triangle its weld collapses without counting it in degenerateCount, so a built mesh is checked by its triangle_count against the triangles given
- [ ] backlog: where a paved region meets a box or hull at its own height (a ramp's toe on a slab), a wheel may feel the 5 mm settle difference; measure it at the ramp toes and kerbs

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 the binding mirrors b3MeshData whole and reads a built mesh's vertices, triangles and material indices (physics/box3d.sh test: 83 passed)
- 2026-12-16 each paved region is one mesh (sim/paving), the 23 seams pass within 0.082 mm, the lane seams baselined on a seamless paved slab, the drawing pixel-identical; D-BI2B7SFTJORIACPV supersedes D-DD5YX23AM4W3IDTS
